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
    /// Called when the game ends (everyone had a turn) or I leave. Opens 10-E.
    var onFinish: (TabooSessionResult) -> Void

    init(players: [LobbyPlayer] = TabooGameView.samplePlayers(me: 0),
         totalSeconds: Int = 180,
         onFinish: @escaping (TabooSessionResult) -> Void = { _ in }) {
        self.players = players
        self.totalSeconds = totalSeconds
        self.onFinish = onFinish
    }

    /// The host (first player) starts.
    @State private var turnIndex = 0
    @State private var points: [UUID: Int] = [:]
    @State private var latestGuess: TabooGuess?
    @State private var turnsPlayed = 0
    @State private var played: Set<Int> = []   // who already explained
    @State private var startDate = Date()
    @State private var didFinish = false
    /// Who explains next, shown for 2 seconds before their turn starts.
    @State private var handoff: LobbyPlayer?

    private var meIndex: Int { players.firstIndex(where: \.isMe) ?? 0 }

    /// Players who haven't explained yet, in room order after the one explaining now.
    private var waiting: [LobbyPlayer] {
        (1..<max(players.count, 1)).map { (turnIndex + $0) % players.count }
            .filter { !played.contains($0) }
            .map { players[$0] }
    }

    var body: some View {
        ZStack {
            if turnIndex == meIndex {
                TabooMyTurnView(
                    players: players,
                    totalSeconds: totalSeconds,
                    onExit: finish,
                    onPassTurn: { next in pass(to: next) },
                    nextChoices: waiting
                )
                .transition(.opacity)
            } else {
                TabooOthersTurnView(
                    players: players,
                    explainerIndex: turnIndex,
                    points: points,
                    latestGuess: latestGuess,
                    totalSeconds: totalSeconds,
                    onExit: finish,
                    onTimeUp: {
                        // Pretend the explainer taps "عط الدور" (Game Center will do this for real)
                        let next = waiting.first
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            pass(to: next)
                        }
                    }
                )
                .id(turnIndex)
                .transition(.opacity)
            }

            if let handoff {
                TabooTurnHandoff(player: handoff, isMe: handoff.isMe)
                    .transition(.opacity)
                    .zIndex(1)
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

    /// The game ends after every player had one turn.
    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        let me = players[meIndex]
        let minutes = max(1, Int(Date().timeIntervalSince(startDate) / 60))
        onFinish(TabooSessionResult(minutes: minutes,
                                    wordsIGuessed: points[me.id] ?? 0,
                                    rounds: max(turnsPlayed, 1)))
    }

    private func pass(to next: LobbyPlayer?) {
        turnsPlayed += 1
        played.insert(turnIndex)
        if played.count >= players.count { finish(); return }
        guard let next, let index = players.firstIndex(where: { $0.id == next.id }) else { return }
        // Show "دورك!" / "الدور على …" for 2 seconds, then start the new turn
        // (so the popup doesn't eat the new explainer's time).
        withAnimation(.easeOut(duration: 0.25)) { handoff = next }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeInOut(duration: 0.4)) {
                turnIndex = index
                handoff = nil
            }
        }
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
