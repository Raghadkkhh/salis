//
//  GroupModels.swift
//  salis
//
//  The small data types the group games share: players, room codes, Taboo words,
//  guesses and what a session gives the result screen.
//

import SwiftUI

struct LobbyPlayer: Identifiable {
    let id = UUID()
    let name: String
    let isMe: Bool
    let isReady: Bool
    let avatar: Avatar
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
