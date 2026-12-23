//
//  TabooGameView.swift
//  salis
//
//  Picks the right screen for whose turn it is, on this phone:
//  my turn → 10-B (TabooMyTurnView), someone else's → 10-C (TabooOthersTurnView).
//  For now it plays alone: when another player's time ends, they pass the turn after 2 seconds.
//  Game Center will send the real turn changes later.
//

import SwiftUI

struct TabooGameView: View {

    var players: [LobbyPlayer]
    var totalSeconds: Int
    var onExit: () -> Void

    init(players: [LobbyPlayer] = TabooGameView.samplePlayers(me: 0),
         totalSeconds: Int = 180,
         onExit: @escaping () -> Void = {}) {
        self.players = players
        self.totalSeconds = totalSeconds
        self.onExit = onExit
    }

    /// The host (first player) starts.
    @State private var turnIndex = 0
    @State private var points: [UUID: Int] = [:]
    @State private var latestGuess: TabooGuess?

    private var meIndex: Int { players.firstIndex(where: \.isMe) ?? 0 }

    var body: some View {
        ZStack {
            if turnIndex == meIndex {
                TabooMyTurnView(
                    players: players,
                    totalSeconds: totalSeconds,
                    onExit: onExit,
                    onPassTurn: { next in pass(to: next) }
                )
                .transition(.opacity)
            } else {
                TabooOthersTurnView(
                    players: players,
                    explainerIndex: turnIndex,
                    points: points,
                    latestGuess: latestGuess,
                    totalSeconds: totalSeconds,
                    onExit: onExit,
                    onTimeUp: {
                        // Pretend the explainer taps "عط الدور" (Game Center will do this for real)
                        let next = players[(turnIndex + 1) % players.count]
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            pass(to: next)
                        }
                    }
                )
                .id(turnIndex)
                .transition(.opacity)
            }
        }
        .task(id: turnIndex) { await pretendGuesses() }
    }

    /// For now: while someone else explains, a player guesses right every 6 seconds
    /// (me first, so I can see "+١ لك"). Game Center will send the real guesses.
    private func pretendGuesses() async {
        guard turnIndex != meIndex else { return }
        var guessers = players.indices.filter { $0 != turnIndex }
        if let mine = guessers.firstIndex(of: meIndex) { guessers.insert(guessers.remove(at: mine), at: 0) }
        var elapsed = 0, k = 0
        while elapsed + 6 < totalSeconds {
            try? await Task.sleep(for: .seconds(6))
            if Task.isCancelled { return }
            elapsed += 6
            let player = players[guessers[k % guessers.count]]
            let word = Self.sampleWords[k % Self.sampleWords.count]
            k += 1
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                points[player.id, default: 0] += 1
            }
            latestGuess = TabooGuess(playerID: player.id, word: word)
        }
    }

    static let sampleWords: [TabooWord] = [
        TabooWord(word: "شاي", forbidden: ["كوب", "سكر", "نعناع", "حار", "إبريق"]),
        TabooWord(word: "بحر", forbidden: ["موج", "ماء", "سباحة", "شاطئ", "أزرق"]),
        TabooWord(word: "طيارة", forbidden: ["سفر", "مطار", "جناح", "تذكرة", "سماء"])
    ]

    private func pass(to next: LobbyPlayer?) {
        guard let next, let index = players.firstIndex(where: { $0.id == next.id }) else { return }
        withAnimation(.easeInOut(duration: 0.4)) { turnIndex = index }
    }

    /// Five sample players; `me` says which one holds this phone.
    static func samplePlayers(me: Int) -> [LobbyPlayer] {
        let list: [(String, Avatar)] = [("ريم", .girlLongHair), ("سلطان", .boyShemagh), ("نورة", .girlHijab),
                                        ("عبدالله", .boyGlasses), ("هيا", .girlHeadphones)]
        return list.enumerated().map { i, item in
            LobbyPlayer(name: item.0, isMe: i == me, isReady: true, avatar: item.1)
        }
    }
}

#Preview("جوال ريم (تبدأ)") {
    TabooGameView(totalSeconds: 15)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

#Preview("جوال سلطان") {
    TabooGameView(players: TabooGameView.samplePlayers(me: 1), totalSeconds: 15)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
