//
//  TabooGameOver.swift
//  salis
//
//  10-H: shown on every phone when everyone has had a turn.
//  Each player picks for themselves:
//  - "نلعب مرة ثانية": stays in the same room and plays again with everyone else
//    who picked it too.
//  - "ننهي اللعبة": leaves and goes to the result screen (10-E), which saves to رحلتي.
//  For now the other players pick at random. Game Center will send their real choices.
//

import SwiftUI

struct TabooGameOver: View {
    let players: [LobbyPlayer]
    /// Words I guessed in this game.
    let myWords: Int
    /// Called with everyone who picked "play again" (me included).
    var onPlayAgain: ([LobbyPlayer]) -> Void = { _ in }
    var onEnd: () -> Void = {}

    private enum Choice { case again, leave }

    @State private var choices: [UUID: Choice] = [:]
    @State private var appeared = false
    @State private var didStart = false

    private var me: LobbyPlayer? { players.first(where: \.isMe) }
    private var others: [LobbyPlayer] { players.filter { !$0.isMe } }
    private var myChoice: Choice? { me.flatMap { choices[$0.id] } }
    private var everyoneChose: Bool { others.allSatisfy { choices[$0.id] != nil } }
    private var stayers: [LobbyPlayer] { others.filter { choices[$0.id] == .again } }

    private var summary: String {
        if myWords == 0 { return "كل واحد شرح مرة. وش رايكم؟" }
        return "خمّنت \(TabooMyTurnView.wordsPhrase(myWords)) في هاللعبة"
    }

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()

            card
                .padding(.horizontal, SalisSpacing.lg)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { appeared = true }
        }
        .task { await pretendOthersChoose() }
        .onChange(of: everyoneChose) { _, done in if done { startIfReady() } }
        .sensoryFeedback(.success, trigger: appeared) { _, shown in shown }
    }

    private var card: some View {
        VStack(spacing: SalisSpacing.md) {
            Text("🎉")
                .font(.system(size: 44))
                .frame(width: 88, height: 88)
                .background(GroupTheme.button.opacity(0.25), in: Circle())
                .accessibilityHidden(true)

            Text("انتهت الجولات!")
                .font(GroupTheme.largeTitle)
                .foregroundStyle(GroupTheme.text)
                .accessibilityAddTraits(.isHeader)

            Text(summary)
                .font(GroupTheme.body)
                .foregroundStyle(GroupTheme.textSecondary)
                .multilineTextAlignment(.center)

            playersRow

            buttons
        }
        .padding(SalisSpacing.xl)
        .frame(maxWidth: .infinity)
        .background(GroupTheme.modal, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(GroupTheme.border, lineWidth: 1))
    }

    // MARK: Who stays

    private var playersRow: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(others) { player in
                PlayerChoiceBadge(player: player, status: status(of: player))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, GroupTheme.gutter)
        .background(GroupTheme.card2, in: .rect(cornerRadius: GroupTheme.radiusCard))
    }

    private func status(of player: LobbyPlayer) -> PlayerChoiceBadge.Status {
        switch choices[player.id] {
        case .again: return .again
        case .leave: return .left
        case nil: return .thinking
        }
    }

    // MARK: Buttons

    @ViewBuilder private var buttons: some View {
        if myChoice == .again {
            waitingNote
        } else {
            Button(action: playAgain) {
                Text("نلعب مرة ثانية")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
            .accessibilityHint("تبقى في نفس الغرفة مع اللي يبون يلعبون")

            Button(action: onEnd) {
                Text("ننهي اللعبة")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .overlay(RoundedRectangle(cornerRadius: GroupTheme.radiusButton)
                        .stroke(GroupTheme.indigoLight, lineWidth: 1))
            }
            .accessibilityHint("تطلع وتقيّم الجلسة")
        }
    }

    @ViewBuilder private var waitingNote: some View {
        if everyoneChose && stayers.isEmpty {
            Text("ما أحد بقى للعبة ثانية")
                .font(GroupTheme.body)
                .foregroundStyle(GroupTheme.textSecondary)
            Button(action: onEnd) {
                Text("ننهي اللعبة")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
        } else {
            HStack(spacing: 8) {
                ProgressView()
                    .tint(GroupTheme.text)
                Text("ننتظر الباقين يختارون…")
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.textSecondary)
            }
            .frame(height: GroupTheme.mainButtonHeight)
        }
    }

    // MARK: Actions

    private func playAgain() {
        guard let me else { return }
        withAnimation(.easeOut(duration: 0.2)) { choices[me.id] = .again }
        startIfReady()
    }

    /// Starts the new game once I picked "again" and everyone else has chosen,
    /// with the players who stayed. Nobody stayed: I can only end.
    private func startIfReady() {
        guard !didStart, myChoice == .again, everyoneChose, let me, !stayers.isEmpty else { return }
        didStart = true
        Task {
            try? await Task.sleep(for: .seconds(1))
            onPlayAgain(players.filter { $0.id == me.id || choices[$0.id] == .again })
        }
    }

    /// For now: each other player picks after 1–4 seconds (most of them stay).
    private func pretendOthersChoose() async {
        for player in others.shuffled() {
            try? await Task.sleep(for: .seconds(Double.random(in: 1...3)))
            if Task.isCancelled { return }
            let stays = Double.random(in: 0...1) < 0.7
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                choices[player.id] = stays ? .again : .leave
            }
        }
    }
}

/// One player under "انتهت الجولات": avatar, name and what they picked.
private struct PlayerChoiceBadge: View {
    enum Status { case thinking, again, left }

    let player: LobbyPlayer
    let status: Status

    private var label: String {
        switch status {
        case .thinking: return "يفكر…"
        case .again: return "بيلعب ✓"
        case .left: return "طلع"
        }
    }

    private var color: Color {
        switch status {
        case .thinking: return GroupTheme.textHint
        case .again: return GroupTheme.button
        case .left: return GroupTheme.textHint
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            PlayerAvatar(avatar: player.avatar, size: 40)
                .opacity(status == .left ? 0.4 : 1)
            Text(player.name)
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textOnCard)
                .lineLimit(1)
            Text(label)
                .font(GroupTheme.caption.weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("10-H انتهت الجولات") {
    ZStack {
        GroupBackground()
        TabooGameOver(players: TabooGameView.samplePlayers(me: 0), myWords: 3)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
