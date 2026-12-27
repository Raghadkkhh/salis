//
//  OnboardingModels.swift
//  salis
//
//  Data used by onboarding: the goals, the saved profile, and the verse.
//

import Foundation

/// The five goals on screen 0-D, in the order they are shown.
enum Goal: String, CaseIterable, Identifiable, Hashable {
    case strategies
    case confidence
    case dailyConversations
    case professional
    case consistency

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .strategies: return L10n.Goals.strategies
        case .confidence: return L10n.Goals.confidence
        case .dailyConversations: return L10n.Goals.daily
        case .professional: return L10n.Goals.professional
        case .consistency: return L10n.Goals.consistency
        }
    }

    /// The number in the badge: 1 to 5.
    var position: Int {
        (Goal.allCases.firstIndex(of: self) ?? 0) + 1
    }
}

/// What onboarding saves on the phone.
struct UserProfile: Equatable {
    var goals: [Goal]
    var completedAt: Date
}

/// One line of the verse (screens 0-B and 0-C).
struct VersePhrase: Identifiable {
    let id: Int
    /// The ayah number in Arabic digits, shown as ﴿٢٥﴾
    let ayah: String
    let text: LocalizedStringResource
    let meaning: LocalizedStringResource

    static let all: [VersePhrase] = [
        VersePhrase(id: 0, ayah: "٢٥", text: L10n.Verse.phrase1, meaning: L10n.Verse.meaning1),
        VersePhrase(id: 1, ayah: "٢٦", text: L10n.Verse.phrase2, meaning: L10n.Verse.meaning2),
        VersePhrase(id: 2, ayah: "٢٧", text: L10n.Verse.phrase3, meaning: L10n.Verse.meaning3),
        VersePhrase(id: 3, ayah: "٢٨", text: L10n.Verse.phrase4, meaning: L10n.Verse.meaning4)
    ]
}
