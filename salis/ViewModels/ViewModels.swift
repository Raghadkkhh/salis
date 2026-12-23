//
//  ViewModels.swift
//  salis
//
//  AppViewModel: onboarding (first launch) → home.
//  OnboardingViewModel: the four onboarding screens.
//

import Foundation
import Observation
import SwiftUI

@Observable
@MainActor
final class AppViewModel {
    enum Phase {
        case onboarding
        case home
    }

    private(set) var phase: Phase = .onboarding
    private(set) var profile: UserProfile? = nil
    /// Created when onboarding starts, so each run starts fresh.
    private(set) var onboarding: OnboardingViewModel? = nil

    private let storage: OnboardingStorage

    /// First launch opens on أهلا, returning users open on home.
    init(storage: OnboardingStorage = OnboardingStorage()) {
        self.storage = storage
        let saved = storage.load()
        self.profile = saved
        if saved == nil {
            self.phase = .onboarding
            self.onboarding = makeOnboarding()
        } else {
            self.phase = .home
        }
    }

    /// Temporary, for testing: forget onboarding and show it again.
    func resetOnboarding() {
        storage.clear()
        profile = nil
        onboarding = makeOnboarding()
        show(.onboarding)
    }

    private func makeOnboarding() -> OnboardingViewModel {
        OnboardingViewModel(onFinish: { [weak self] goals in
            self?.finishOnboarding(goals: goals)
        })
    }

    private func finishOnboarding(goals: [Goal]) {
        let newProfile = UserProfile(goals: goals, completedAt: Date())
        storage.save(newProfile)
        profile = newProfile
        show(.home)
    }

    private func show(_ next: Phase) {
        withAnimation(.easeInOut(duration: 0.6)) {
            phase = next
        }
    }
}

// MARK: - Onboarding

@Observable
@MainActor
final class OnboardingViewModel {

    enum Step {
        case welcome
        case prayer
        case beforeWeStart
        case goals
    }

    private(set) var step: Step = .welcome

    // MARK: Content

    struct Highlight: Identifiable {
        let id: Int
        let title: LocalizedStringResource
        let color: Color
    }

    /// The three chips on 0-A.
    let highlights: [Highlight] = [
        Highlight(id: 0, title: L10n.Welcome.highlightSolo, color: Color.coral500),
        Highlight(id: 1, title: L10n.Welcome.highlightGroup, color: Color.yellow500),
        Highlight(id: 2, title: L10n.Welcome.highlightProgress, color: Color.indigo200)
    ]

    let phrases = VersePhrase.all
    let goals = Goal.allCases

    // MARK: Screen state

    /// 0-B: the verse fades in.
    private(set) var isVerseVisible = false

    /// 0-C: how many yellow phrases and grey meanings are showing.
    private(set) var visiblePhrases = 0
    private(set) var visibleMeanings = 0
    var allCardsShown: Bool { visibleMeanings == phrases.count }

    /// 0-D: picked goals.
    private(set) var selectedGoals: Set<Goal> = []
    var canFinish: Bool { !selectedGoals.isEmpty }

    // MARK: Private

    private let onFinish: ([Goal]) -> Void
    private var timer: Task<Void, Never>?

    init(onFinish: @escaping ([Goal]) -> Void) {
        self.onFinish = onFinish
    }

    // MARK: 0-A أهلا

    func startTapped() {
        go(to: .prayer)
    }

    // MARK: 0-B الدعاء

    /// Fades the verse in, then continues by itself after 6 seconds.
    func prayerAppeared() {
        timer?.cancel()
        timer = Task { [weak self] in
            guard await OnboardingViewModel.pause(milliseconds: 300) else { return }
            self?.isVerseVisible = true
            guard await OnboardingViewModel.pause(milliseconds: 6000) else { return }
            self?.prayerTapped()
        }
    }

    /// The design has no button: tapping anywhere continues.
    func prayerTapped() {
        guard step == .prayer else { return }
        go(to: .beforeWeStart)
    }

    // MARK: 0-C قبل ما نبدأ

    /// Yellow phrase, then grey meaning 0.6 s later, then the next card 1 s later.
    /// With VoiceOver on, all cards show at once.
    func cardsAppeared(showAllAtOnce: Bool) {
        if showAllAtOnce {
            showAllCards()
            return
        }
        guard visiblePhrases == 0 else { return }
        let count = phrases.count
        timer?.cancel()
        timer = Task { [weak self] in
            guard await OnboardingViewModel.pause(milliseconds: 500) else { return }
            for index in 0..<count {
                self?.visiblePhrases = index + 1
                guard await OnboardingViewModel.pause(milliseconds: 600) else { return }
                self?.visibleMeanings = index + 1
                if index < count - 1 {
                    guard await OnboardingViewModel.pause(milliseconds: 1000) else { return }
                }
            }
        }
    }

    /// Tapping the cards shows all of them straight away.
    func showAllCards() {
        timer?.cancel()
        visiblePhrases = phrases.count
        visibleMeanings = phrases.count
    }

    func beforeWeStartContinueTapped() {
        go(to: .goals)
    }

    // MARK: 0-D حدد أهدافك

    func isSelected(_ goal: Goal) -> Bool {
        selectedGoals.contains(goal)
    }

    func toggle(_ goal: Goal) {
        if selectedGoals.contains(goal) {
            selectedGoals.remove(goal)
        } else {
            selectedGoals.insert(goal)
        }
    }

    func finishTapped() {
        guard canFinish else { return }
        onFinish(goals.filter { selectedGoals.contains($0) })
    }

    // MARK: Helpers

    /// Every screen change is a soft fade.
    private func go(to next: Step) {
        timer?.cancel()
        withAnimation(.easeInOut(duration: 0.6)) {
            step = next
        }
    }

    /// Waits, and returns false if the wait was cancelled (the screen changed).
    private static func pause(milliseconds: Int) async -> Bool {
        do {
            try await Task.sleep(for: .milliseconds(milliseconds))
            return true
        } catch {
            return false
        }
    }
}
