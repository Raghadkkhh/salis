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

    /// خيار «هدف آخر» اللي يكتبه المستخدم
    static let maxOtherGoalLength = 60
    static let otherGoalKey = "salis.onboarding.otherGoal"
    private(set) var isOtherSelected = false
    var otherGoalText = "" {
        didSet {
            if otherGoalText.count > Self.maxOtherGoalLength {
                otherGoalText = String(otherGoalText.prefix(Self.maxOtherGoalLength))
            }
        }
    }
    private var trimmedOtherGoal: String {
        otherGoalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    var hasOtherGoal: Bool { isOtherSelected && !trimmedOtherGoal.isEmpty }
    var selectedCount: Int { selectedGoals.count + (isOtherSelected ? 1 : 0) }
    var canFinish: Bool { !selectedGoals.isEmpty || isOtherSelected }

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

    /// Each verse stays this long (3 seconds) before the next one, in milliseconds.
    private static let verseTime = 3000
    /// The meaning appears shortly after its verse.
    private static let meaningDelay = 600

    func cardsAppeared(showAllAtOnce: Bool) {
        if showAllAtOnce {
            showAllCards()
            return
        }
        guard visiblePhrases == 0 else { return }
        playVerses(startDelay: 300)
    }

    /// A tap shows only the next verse, then its 3 seconds start again.
    func cardsTapped() {
        visibleMeanings = visiblePhrases
        guard visiblePhrases < phrases.count else { return }
        playVerses(startDelay: 0)
    }

    private func playVerses(startDelay: Int) {
        timer?.cancel()
        timer = Task { [weak self] in
            guard await OnboardingViewModel.pause(milliseconds: startDelay) else { return }
            while self?.showNextVerse() == true {
                guard await OnboardingViewModel.pause(milliseconds: OnboardingViewModel.meaningDelay) else { return }
                self?.showCurrentMeaning()
                guard await OnboardingViewModel.pause(milliseconds: OnboardingViewModel.verseTime - OnboardingViewModel.meaningDelay) else { return }
            }
        }
    }

    private func showNextVerse() -> Bool {
        guard visiblePhrases < phrases.count else { return false }
        visiblePhrases += 1
        return true
    }

    private func showCurrentMeaning() {
        visibleMeanings = visiblePhrases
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

    func toggleOther() {
        isOtherSelected.toggle()
    }

    /// وضع التعديل من صفحة «حسابي»: يبدأ من الأهداف المحفوظة، و«متابعة» تحفظ وترجع
    private(set) var isEditing = false

    func loadForEditing(goals saved: [Goal], other: String) {
        isEditing = true
        selectedGoals = Set(saved)
        isOtherSelected = !other.isEmpty
        otherGoalText = other
    }

    private func saveEdits() {
        let chosen = goals.filter { selectedGoals.contains($0) }
        UserDefaults.standard.set(chosen.map { $0.rawValue }, forKey: "salis.onboarding.goals")
        if hasOtherGoal {
            UserDefaults.standard.set(trimmedOtherGoal, forKey: Self.otherGoalKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.otherGoalKey)
        }
        onFinish(chosen)
    }

    func finishTapped() {
        guard canFinish else { return }
        if isEditing {
            saveEdits()
            return
        }
        go(to: .profile)
    }

    func profileFinishTapped() {
        guard canFinish, canFinishProfile else { return }
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(name, forKey: PlayerStorageKey.name)
        UserDefaults.standard.set(avatar.rawValue, forKey: PlayerStorageKey.avatar)
        if hasOtherGoal {
            UserDefaults.standard.set(trimmedOtherGoal, forKey: Self.otherGoalKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.otherGoalKey)
        }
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
/// عشان نقدر نعرض صفحة الأهداف كـ fullScreenCover من صفحة «حسابي»
extension OnboardingViewModel: Identifiable {}
