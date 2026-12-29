//
//  GroupModels.swift
//  salis
//
//  The small data types the group games share: players, room codes, Taboo words,
//  guesses and what a session gives the result screen.
//

import SwiftUI

struct LobbyPlayer: Identifiable {
    /// With Game Center this comes from the player's Game Center id, so it is the same on every phone.
    var id = UUID()
    let name: String
    let isMe: Bool
    let isReady: Bool
    let avatar: Avatar
    /// Made the room (or became the host when the old one left). Only the host's card is lit.
    var isHost = false
}

enum RoomCode {
    /// A random 4-digit code (1000 to 9999), written in Arabic digits, e.g. ٤٨٢٧.
    static func make() -> String {
        let number = Int.random(in: 1000...9999)
        let arabicDigits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(String(number).map { arabicDigits[Int(String($0))!] })
    }
}

extension RoomCode {
    /// Keeps only digits (Western or Arabic) and writes them in Arabic digits.
    static func arabicDigits(_ text: String) -> String {
        let arabic: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(text.compactMap { ch -> Character? in
            if let value = ch.wholeNumberValue { return arabic[value] }
            return nil
        })
    }
}

struct TabooWord: Identifiable {
    let id = UUID()
    let word: String
    let forbidden: [String]
}

/// Someone guessed the word: who, and which word (Game Center will send this).
struct TabooGuess: Identifiable, Equatable {
    let id = UUID()
    let playerID: UUID
    let word: TabooWord

    static func == (a: TabooGuess, b: TabooGuess) -> Bool { a.id == b.id }
}

/// What one game session gives the result screen.
struct TabooSessionResult: Equatable {
    var minutes: Int
    var wordsIGuessed: Int
    var rounds: Int
}

// MARK: - Ratings after a group session (for رحلتي)

/// Which group game a session was.
enum GroupGameKind: String, Codable {
    case taboo      // قول بس لا تقول
    case diwaniya   // ديوانية سلس
}

/// One group session the person rated after "احفظ وكمّل".
struct GroupSessionRating: Codable, Identifiable, Equatable {
    var id = UUID()
    let game: GroupGameKind
    let date: Date
    /// How long the session was, in minutes.
    let minutes: Int
    /// Taboo: words I guessed. Diwaniya: times I talked.
    let count: Int
    /// "كم نسبة استفادتك من الجلسة؟" 1 to 5
    let benefit: Int
    /// "ما مدى ثقتك بنفسك خلال الجلسة؟" 1 to 5
    let confidence: Int
}

/// Saves the ratings on the phone (UserDefaults), newest last.
/// رحلتي (ProfileProgress) reads from here: count, averages, and the list.
enum GroupSessionStore {
    /// ⚠︎ Shared key: the profile reads it too.
    static let storageKey = "groupSessionRatings"

    static func all(in defaults: UserDefaults = .standard) -> [GroupSessionRating] {
        guard let data = defaults.data(forKey: storageKey),
              let list = try? JSONDecoder().decode([GroupSessionRating].self, from: data) else { return [] }
        return list
    }

    static func save(_ rating: GroupSessionRating, in defaults: UserDefaults = .standard) {
        var list = all(in: defaults)
        list.append(rating)
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: storageKey)
        }
    }

    /// Saves a finished session with its two ratings.
    static func save(game: GroupGameKind, result: TabooSessionResult, benefit: Int, confidence: Int,
                     in defaults: UserDefaults = .standard) {
        save(GroupSessionRating(game: game, date: .now, minutes: result.minutes,
                                count: result.wordsIGuessed, benefit: benefit, confidence: confidence),
             in: defaults)
    }

    /// How many group sessions the person rated (for "تطورك في التواصل مع الآخرين").
    static func count(in defaults: UserDefaults = .standard) -> Int { all(in: defaults).count }

    /// Average of "الاستفادة" (1 to 5), nil before the first session.
    static func averageBenefit(in defaults: UserDefaults = .standard) -> Double? {
        let list = all(in: defaults)
        guard !list.isEmpty else { return nil }
        return Double(list.map(\.benefit).reduce(0, +)) / Double(list.count)
    }

    /// Average of "الثقة" (1 to 5), nil before the first session.
    static func averageConfidence(in defaults: UserDefaults = .standard) -> Double? {
        let list = all(in: defaults)
        guard !list.isEmpty else { return nil }
        return Double(list.map(\.confidence).reduce(0, +)) / Double(list.count)
    }
}
