//
//  TabooGameView.swift
//  salis
//
//  Picks the right screen for whose turn it is, on this phone:
//  my turn → 10-B (TabooMyTurnView), someone else's → 10-C (TabooOthersTurnView).
//  When a turn ends: 15 seconds to talk about it (10-G, anyone can skip), then a random
//  player who hasn't explained yet gets the turn ("دورك!" popup, 10-F), and only then
//  their timer starts. Game Center will send all of this to the other phones later.
//

import SwiftUI

struct TabooGameView: View {

    /// Everyone in the room now (fewer after "نلعب مرة ثانية" if some left).
    @State private var players: [LobbyPlayer]
    var totalSeconds: Int
    /// Called when the game ends (everyone had a turn) or I leave. Opens 10-E.
    var onFinish: (TabooSessionResult) -> Void

    /// Real players on other phones (Game Center). Off: sample players and pretend guesses.
    var online = false
    @State private var session = GameCenterSession.shared

    init(players: [LobbyPlayer] = TabooGameView.samplePlayers(me: 0),
         totalSeconds: Int = 180,
         online: Bool = false,
         firstExplainer: UUID? = nil,
         onFinish: @escaping (TabooSessionResult) -> Void = { _ in }) {
        self._players = State(initialValue: players)
        self.online = online
        let first = firstExplainer.flatMap { id in players.firstIndex { $0.id == id } }
            ?? players.indices.randomElement() ?? 0
        self._turnIndex = State(initialValue: first)
        // The game opens with "دورك!" / "الدور على …" for whoever was picked first
        self._handoff = State(initialValue: players.isEmpty ? nil : players[first])
        self.totalSeconds = totalSeconds
        self.onFinish = onFinish
    }

    /// Who explains now. The first one is random too (set in init).
    @State private var turnIndex: Int
    /// Goes up at the start of every turn, so each turn's screen (and timer) starts fresh.
    @State private var turnNumber = 0
    @State private var points: [UUID: Int] = [:]
    @State private var latestGuess: TabooGuess?
    @State private var turnsPlayed = 0
    @State private var played: Set<Int> = []   // who already explained
    @State private var startDate = Date()
    @State private var didFinish = false
    /// Who explains next, shown for 2 seconds before their turn starts.
    @State private var handoff: LobbyPlayer?
    /// The talk break after a turn (10-G): who just explained.
    @State private var breakAfter: LobbyPlayer?
    /// Words guessed in the turn that is playing now.
    @State private var turnWords = 0
    @State private var turnEnded = false
    /// 10-H: everyone had a turn; play again or end.
    @State private var showGameOver = false
    /// Words I guessed in earlier games of this session (before "نلعب مرة ثانية").
    @State private var myEarlierWords = 0
    /// For now one other player has their mic off, to show the badge. Game Center will send the real ones.
    @State private var mutedIDs: Set<UUID> = []
    /// The 112 words in a random order, shuffled again at the start of every turn.
    @State private var deck: [TabooWord] = CloudContent.tabooWords.shuffled()

    private var meIndex: Int { players.firstIndex(where: \.isMe) ?? 0 }

    var body: some View {
        ZStack {
            if handoff != nil {
                // Between turns: nothing behind the popup, so no timer runs early
                GroupBackground()
            } else if turnIndex == meIndex {
                TabooMyTurnView(
                    players: players,
                    words: deck,
                    totalSeconds: totalSeconds,
                    onExit: finish,
                    onGuessed: { player, word in
                        points[player.id, default: 0] += 1
                        turnWords += 1
                        if online {
                            session.send(.guess(player: player.id, word: word.word, forbidden: word.forbidden))
                        }
                    },
                    onTimeUp: {
                        if online { session.send(.turnEnd) }
                        endTurn()
                    },
                    mutedIDs: online ? session.mutedIDs : mutedIDs   // who has the mic off, live
                )
                .id(turnNumber)
                .transition(.opacity)
            } else {
                TabooOthersTurnView(
                    players: players,
                    explainerIndex: turnIndex,
                    points: points,
                    latestGuess: latestGuess,
                    totalSeconds: totalSeconds,
                    onExit: finish,
                    onTimeUp: endTurn,
                    mutedIDs: online ? session.mutedIDs : mutedIDs   // who has the mic off, live
                )
                .id(turnNumber)
                .transition(.opacity)
            }

            if let breakAfter {
                TabooDiscussionBreak(explainer: breakAfter, wordsGuessed: turnWords,
                                     onDone: startNextTurn)
                    .transition(.opacity)
                    .zIndex(1)
            }

            if showGameOver {
                TabooGameOver(players: players,
                              myWords: points[players[meIndex].id] ?? 0,
                              onPlayAgain: playAgain,
                              onEnd: finish)
                    .transition(.opacity)
                    .zIndex(1)
            }

            if let handoff {
                TabooTurnHandoff(player: handoff, isMe: handoff.isMe)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task(id: turnNumber) { if !online { await pretendGuesses() } }
        .task { await showFirstTurn() }
        .onAppear {
            if online {
                session.onGameMessage = { message in receive(message) }
            } else if let someone = players.filter({ !$0.isMe }).randomElement() {
                mutedIDs = [someone.id]
            }
        }
        .onDisappear { if online { session.onGameMessage = nil } }
        // Someone left the room in the middle of the game: take them out of it
        .onChange(of: session.players.map(\.id)) { _, inRoom in
            if online { removeLeavers(stillHere: Set(inRoom)) }
        }
    }

    // MARK: Someone left

    /// Players who left the room leave the game too: their picture goes, and if it was their
    /// turn, the next turn starts (before, the game stayed on them and waited forever).
    private func removeLeavers(stillHere: Set<UUID>) {
        let leavers = players.filter { !$0.isMe && !stillHere.contains($0.id) }
        guard !leavers.isEmpty, !didFinish else { return }
        let explainer = players.indices.contains(turnIndex) ? players[turnIndex].id : nil
        let playedIDs = Set(played.compactMap { players.indices.contains($0) ? players[$0].id : nil })
        let explainerLeft = leavers.contains { $0.id == explainer }

        withAnimation(.easeOut(duration: 0.25)) {
            players.removeAll { p in leavers.contains { $0.id == p.id } }
            played = Set(players.indices.filter { playedIDs.contains(players[$0].id) })
            if let explainer, let index = players.firstIndex(where: { $0.id == explainer }) {
                turnIndex = index
            } else {
                turnIndex = min(turnIndex, max(players.count - 1, 0))
            }
            if let h = handoff, leavers.contains(where: { $0.id == h.id }) { handoff = nil }
        }

        // Only me left: the game can't go on
        if players.count < 2 {
            withAnimation(.easeOut(duration: 0.25)) { breakAfter = nil; showGameOver = true }
            return
        }
        // The one explaining left: their turn ends now and the next one starts
        if explainerLeft, !turnEnded, breakAfter == nil, !showGameOver {
            turnEnded = true
            // Everyone still here already explained: the game is over (on every phone)
            if played.count >= players.count {
                withAnimation(.easeOut(duration: 0.25)) { showGameOver = true }
                return
            }
            if !online || session.isHost {
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    startNextTurn()
                }
            }
        }
    }

    // MARK: Online (Game Center)

    /// A move from another phone.
    private func receive(_ message: GroupMessage) {
        switch message {
        case .guess(let playerID, let word, let forbidden):
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                points[playerID, default: 0] += 1
            }
            turnWords += 1
            latestGuess = TabooGuess(playerID: playerID, word: TabooWord(word: word, forbidden: forbidden))
        case .turnEnd:
            endTurn()
        case .nextTurn(let explainer):
            if let index = players.firstIndex(where: { $0.id == explainer }) { beginTurn(index) }
        case .requestNextTurn:
            // Only once per break: after the next turn starts, the break is gone
            if session.isHost, breakAfter != nil { startNextTurn() }
        case .playAgain(let first):
            restart(first: first)
        default:
            break
        }
    }

    /// For now: while someone else explains, a player guesses right every 6 seconds
    /// (me first, so I can see "+١ لك"). Game Center will send the real guesses.
    private func pretendGuesses() async {
        guard turnNumber > 0, turnIndex != meIndex else { return }
        var guessers = players.indices.filter { $0 != turnIndex }
        if let mine = guessers.firstIndex(of: meIndex) { guessers.insert(guessers.remove(at: mine), at: 0) }
        var elapsed = 0, k = 0
        while elapsed + 6 < totalSeconds {
            try? await Task.sleep(for: .seconds(6))
            if Task.isCancelled { return }
            elapsed += 6
            let player = players[guessers[k % guessers.count]]
            let word = deck[k % max(deck.count, 1)]
            k += 1
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                points[player.id, default: 0] += 1
            }
            turnWords += 1
            latestGuess = TabooGuess(playerID: player.id, word: word)
        }
    }

    /// I leave (exit dialog or "ننهي اللعبة"): opens the result screen (10-E).
    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        let me = players[meIndex]
        let minutes = max(1, Int(Date().timeIntervalSince(startDate) / 60))
        onFinish(TabooSessionResult(minutes: minutes,
                                    wordsIGuessed: myEarlierWords + (points[me.id] ?? 0),
                                    rounds: max(turnsPlayed, 1)))
    }

    /// Time is up for the one explaining: wait a moment, then the talk break (or the end).
    private func endTurn() {
        guard !turnEnded else { return }
        turnEnded = true
        turnsPlayed += 1
        played.insert(turnIndex)
        let explainer = players[turnIndex]
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if played.count >= players.count {
                withAnimation(.easeOut(duration: 0.25)) { showGameOver = true }
                return
            }
            withAnimation(.easeOut(duration: 0.25)) { breakAfter = explainer }
        }
    }

    /// The first popup: 2 seconds, then the first turn (and its timer) starts.
    private func showFirstTurn() async {
        guard turnNumber == 0, handoff != nil else { return }
        try? await Task.sleep(for: .seconds(2))
        withAnimation(.easeInOut(duration: 0.4)) {
            turnNumber = 1
            handoff = nil
        }
    }

    /// "نلعب مرة ثانية": same room, only the players who stayed, a random first explainer.
    /// Online: everyone still in the room plays again, and the host picks who starts.
    private func playAgain(with stayers: [LobbyPlayer]) {
        if online {
            guard session.isHost else { return }   // the host decides for the room
            let first = players.randomElement()?.id ?? players[meIndex].id
            session.send(.playAgain(first: first))
            restart(first: first)
            return
        }
        let me = players[meIndex]
        myEarlierWords += points[me.id] ?? 0
        withAnimation(.easeOut(duration: 0.25)) {
            showGameOver = false
            players = stayers
            turnIndex = 0
            points = [:]
            latestGuess = nil
            played = []
        }
        startNextTurn()
    }

    /// Online "نلعب مرة ثانية": everyone starts a new game with the same first explainer.
    private func restart(first: UUID) {
        let me = players[meIndex]
        myEarlierWords += points[me.id] ?? 0
        withAnimation(.easeOut(duration: 0.25)) {
            showGameOver = false
            points = [:]
            latestGuess = nil
            played = []
            breakAfter = nil
        }
        if let index = players.firstIndex(where: { $0.id == first }) { beginTurn(index) }
    }

    /// After the talk break: a random player who hasn't explained yet goes next.
    /// Online, the host picks and tells every phone; the others ask the host.
    private func startNextTurn() {
        if online, !session.isHost {
            session.send(.requestNextTurn)
            return
        }
        let left = players.indices.filter { !played.contains($0) }
        guard let index = left.randomElement() else { finish(); return }
        if online { session.send(.nextTurn(explainer: players[index].id)) }
        beginTurn(index)
    }

    /// Shows "دورك!" / "الدور على …", then starts that player's turn.
    private func beginTurn(_ index: Int) {
        guard players.indices.contains(index) else { return }
        guard handoff == nil || handoff?.id != players[index].id else { return }   // already starting
        let next = players[index]
        withAnimation(.easeOut(duration: 0.25)) {
            breakAfter = nil
            handoff = next
        }
        // Show "دورك!" / "الدور على …" for 2 seconds, then start the new turn
        // (so the popup doesn't eat the new explainer's time).
        Task {
            try? await Task.sleep(for: .seconds(2))
            // They may have left during the 2 seconds: then the host picks someone else
            guard let index = players.firstIndex(where: { $0.id == next.id }) else {
                handoff = nil
                if !online || session.isHost { startNextTurn() }
                return
            }
            deck = CloudContent.tabooWords.shuffled()
            withAnimation(.easeInOut(duration: 0.4)) {
                turnWords = 0
                turnEnded = false
                turnIndex = index
                turnNumber += 1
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

#Preview("جوال ريم") {
    TabooGameView(totalSeconds: 15)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

#Preview("جوال سلطان") {
    TabooGameView(players: TabooGameView.samplePlayers(me: 1), totalSeconds: 15)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
