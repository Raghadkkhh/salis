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
    private(set) var onboarding: OnboardingViewModel? = nil

    private let storage: OnboardingStorage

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

@Observable
@MainActor
final class OnboardingViewModel {

    enum Step {
        case prayer
        case beforeWeStart
        case goals
        case profile
    }

    private(set) var step: Step = .prayer

    let phrases = VersePhrase.all
    let goals = Goal.allCases

    private(set) var isVerseVisible = false

    private(set) var visiblePhrases = 0
    private(set) var visibleMeanings = 0

    private(set) var selectedGoals: Set<Goal> = []
    var canFinish: Bool { !selectedGoals.isEmpty }

    static let maxNameLength = 20
    var draftName = "" {
        didSet {
            if draftName.count > Self.maxNameLength {
                draftName = String(draftName.prefix(Self.maxNameLength))
            }
        }
    }
    var avatar: Avatar = .fallback
    var canFinishProfile: Bool {
        !draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private let onFinish: ([Goal]) -> Void
    private var timer: Task<Void, Never>?

    init(onFinish: @escaping ([Goal]) -> Void) {
        self.onFinish = onFinish
    }

    /// The verses fade in and stay. The user moves on with the button.
    func prayerAppeared() {
        timer?.cancel()
        timer = Task { [weak self] in
            guard await OnboardingViewModel.pause(milliseconds: 300) else { return }
            self?.isVerseVisible = true
        }
    }

    func prayerTapped() {
        guard step == .prayer else { return }
        go(to: .beforeWeStart)
    }

    /// How long each verse waits, in milliseconds. Bigger = slower.
    private static let meaningDelay = 1200
    private static let readingTime = 3000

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
                guard await OnboardingViewModel.pause(milliseconds: OnboardingViewModel.meaningDelay) else { return }
                self?.visibleMeanings = index + 1
                if index < count - 1 {
                    guard await OnboardingViewModel.pause(milliseconds: OnboardingViewModel.readingTime) else { return }
                }
            }
        }
    }

    func showAllCards() {
        timer?.cancel()
        visiblePhrases = phrases.count
        visibleMeanings = phrases.count
    }

    func beforeWeStartContinueTapped() {
        go(to: .goals)
    }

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
        go(to: .profile)
    }

    func profileFinishTapped() {
        guard canFinish, canFinishProfile else { return }
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(name, forKey: PlayerStorageKey.name)
        UserDefaults.standard.set(avatar.rawValue, forKey: PlayerStorageKey.avatar)
        onFinish(goals.filter { selectedGoals.contains($0) })
    }

    private func go(to next: Step) {
        timer?.cancel()
        withAnimation(.easeInOut(duration: 0.6)) {
            step = next
        }
    }

    private static func pause(milliseconds: Int) async -> Bool {
        do {
            try await Task.sleep(for: .milliseconds(milliseconds))
            return true
        } catch {
            return false
        }
    }
}
