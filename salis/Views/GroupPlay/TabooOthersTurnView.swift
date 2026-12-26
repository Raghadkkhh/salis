//
//  TabooOthersTurnView.swift
//  salis
//
//  10-C: "قول بس لا تقول" when someone else is explaining.
//  I can't see the word: the card is face down. I guess out loud with the mic.
//

import SwiftUI

/// Someone guessed the word: who, and which word (Game Center will send this).
struct TabooGuess: Identifiable, Equatable {
    let id = UUID()
    let playerID: UUID
    let word: TabooWord

    static func == (a: TabooGuess, b: TabooGuess) -> Bool { a.id == b.id }
}

struct TabooOthersTurnView: View {

    /// Everyone in the room. isMe is me (the one holding this phone).
    var players: [LobbyPlayer]
    /// Who is explaining now (an index in players).
    var explainerIndex: Int
    /// Words each player guessed so far, shown as badges on the avatars.
    var points: [UUID: Int]
    /// The last right guess. When it changes, the card shows the word for a moment.
    var latestGuess: TabooGuess?
    var totalSeconds: Int

    var onExit: () -> Void
    var onTimeUp: () -> Void
    /// Players who turned their mic off (a small badge on their picture).
    var mutedIDs: Set<UUID>

    init(players: [LobbyPlayer],
         explainerIndex: Int,
         points: [UUID: Int] = [:],
         latestGuess: TabooGuess? = nil,
         totalSeconds: Int = 180,
         onExit: @escaping () -> Void = {},
         onTimeUp: @escaping () -> Void = {},
         mutedIDs: Set<UUID> = []) {
        self.players = players
        self.explainerIndex = explainerIndex
        self.points = points
        self.latestGuess = latestGuess
        self.totalSeconds = totalSeconds
        self.onExit = onExit
        self.onTimeUp = onTimeUp
        self.mutedIDs = mutedIDs
    }

    @State private var secondsLeft = 180
    @State private var isMicOn = false
    @State private var showExitAlert = false
    @State private var revealed: TabooGuess?   // the guess being shown now
    @State private var burst = 0

    private var explainer: LobbyPlayer { players[explainerIndex] }
    private var isTimeUp: Bool { secondsLeft == 0 }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: GroupTheme.padding) {
                        playersRow
                        HStack {
                            Spacer()
                            TimerRing(secondsLeft: secondsLeft, totalSeconds: totalSeconds)
                                .countdownHaptics(secondsLeft: secondsLeft)
                                .padding(6)   // room for the beat in the last 10 seconds
                        }
                        if let revealed {
                            revealBanner(for: revealed)
                                .transition(.scale(scale: 0.8).combined(with: .opacity))
                            TabooWordCard(word: revealed.word)
                                .transition(.scale(scale: 0.92).combined(with: .opacity))
                        } else {
                            hiddenCard
                                .transition(.scale(scale: 0.92).combined(with: .opacity))
                        }
                    }
                    .padding(.top, GroupTheme.gutter)
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()   // don't cut the timer when it grows

                bottom
            }
            .padding(.horizontal, GroupTheme.margin)

            if showExitAlert {
                GroupExitDialog(
                    onStay: { withAnimation(.easeOut(duration: 0.2)) { showExitAlert = false } },
                    onLeave: { showExitAlert = false; onExit() }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .task { await runTimer() }
        // Haptics (team rule): my point = .success, someone else's = a light tap
        .sensoryFeedback(trigger: latestGuess) { _, guess in
            guard let guess else { return nil }
            let mine = players.first { $0.id == guess.playerID }?.isMe == true
            return mine ? .success : .impact(weight: .light)
        }
        .onChange(of: latestGuess) { _, guess in
            guard let guess else { return }
            Task { await reveal(guess) }
        }
    }

    // MARK: A right guess: show the word, then hide it again

    private func reveal(_ guess: TabooGuess) async {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            revealed = guess
            burst += 1
        }
        try? await Task.sleep(for: .seconds(3))
        guard revealed?.id == guess.id else { return }   // a newer guess took over
        withAnimation(.easeInOut(duration: 0.35)) { revealed = nil }
    }

    private func revealBanner(for guess: TabooGuess) -> some View {
        let scorer = players.first { $0.id == guess.playerID }
        let isMine = scorer?.isMe == true
        return HStack(spacing: 8) {
            if let scorer {
                PlayerAvatar(avatar: scorer.avatar, size: 28)
            }
            Text(isMine ? "+١ لك! خمّنتها 🎉" : "+١ ل\(scorer?.name ?? "")")
                .font(GroupTheme.body.weight(.semibold))
                .foregroundStyle(isMine ? GroupTheme.buttonText : GroupTheme.text)
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(isMine ? GroupTheme.button : GroupTheme.modal, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    // MARK: Header

    private var header: some View {
        ZStack {
            Text("دور \(explainer.name)")
                .font(GroupTheme.subtitle.weight(.semibold))
                .foregroundStyle(GroupTheme.text)
            HStack {
                IconButton(systemName: "rectangle.portrait.and.arrow.right") {
                    withAnimation(.easeOut(duration: 0.2)) { showExitAlert = true }
                }
                .accessibilityLabel("اطلع من اللعبة")
                Spacer()
            }
        }
    }

    // MARK: Players (yellow ring on the one explaining)

    private var playersRow: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
                let isExplaining = index == explainerIndex
                VStack(spacing: 6) {
                    PlayerAvatar(avatar: player.avatar, size: 48)
                        .padding(3)
                        .overlay(Circle().strokeBorder(isExplaining ? GroupTheme.button : .clear, lineWidth: 3))
                        .overlay(alignment: .bottomLeading) {
                            if let count = points[player.id], count > 0 {
                                PointsBadge(count: count).offset(x: -4, y: 4)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .overlay(alignment: .top) {
                            if revealed?.playerID == player.id {
                                PlusOneBurst().id(burst)
                            }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            if isMuted(player) {
                                MicOffBadge().offset(x: 4, y: 4)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    Text(player.isMe ? "\(player.name) (أنت)" : player.name)
                        .font(GroupTheme.caption)
                        .foregroundStyle(isExplaining ? GroupTheme.button : GroupTheme.textOnCard)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(isExplaining ? "\(player.name)، يشرح الحين" : player.name)
                .accessibilityValue(mutedIDs.contains(player.id) ? "المايك مقفل" : "")
            }
        }
    }

    private func isMuted(_ player: LobbyPlayer) -> Bool {
        player.isMe ? !isMicOn : mutedIDs.contains(player.id)
    }

    // MARK: Face-down card (the word is hidden from me)

    private var hiddenCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .fill(GroupTheme.highlight)
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard - 4)
                .strokeBorder(GroupTheme.background.opacity(0.35),
                              style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                .padding(12)

            // Scattered question marks
            GeometryReader { geo in
                let marks: [(CGFloat, CGFloat, CGFloat)] = [
                    (0.10, 0.15, -12), (0.45, 0.10, 8), (0.88, 0.20, 14), (0.15, 0.55, -6),
                    (0.38, 0.50, 10), (0.85, 0.55, -10), (0.30, 0.82, 6), (0.62, 0.88, -8), (0.75, 0.80, 12)
                ]
                ForEach(0..<marks.count, id: \.self) { i in
                    Text("؟")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(GroupTheme.background.opacity(0.18))
                        .rotationEffect(.degrees(marks[i].2))
                        .position(x: geo.size.width * marks[i].0, y: geo.size.height * marks[i].1)
                }
            }

            VStack(spacing: 10) {
                CardsIllustration()
                    .scaleEffect(0.75)
                    .frame(height: 64)
                Text("قول بس لا تقول")
                    .font(GroupTheme.title.weight(.bold))
                    .foregroundStyle(GroupTheme.background)
            }
        }
        .frame(height: 240)
        .padding(8)
        .background(GroupTheme.border, in: .rect(cornerRadius: GroupTheme.radiusSheet))
        .opacity(isTimeUp ? 0.5 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("الكلمة مخفية. \(explainer.name) يشرحها.")
    }

    // MARK: Bottom: guess with the mic

    private var bottom: some View {
        VStack(spacing: GroupTheme.gutter) {
            VStack(spacing: 4) {
                Text(isTimeUp ? "خلص دور \(explainer.name)" : (revealed != nil ? "جاتكم كلمة جديدة…" : "عرفت الكلمة؟"))
                    .font(GroupTheme.subtitle.weight(.semibold))
                    .foregroundStyle(isTimeUp ? GroupTheme.highlight : GroupTheme.text)
                Text(isTimeUp ? "الدور بينتقل للي بعده" : "اضغط المايك وقل تخمينك")
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.textHint)
            }
            GroupMicButton(isOn: $isMicOn, isLarge: true)
        }
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    // MARK: Timer

    private func runTimer() async {
        secondsLeft = totalSeconds
        while secondsLeft > 0 {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            secondsLeft -= 1
        }
        onTimeUp()
    }
}

#Preview {
    TabooOthersTurnView(
        players: [
            LobbyPlayer(name: "ريم", isMe: false, isReady: true, avatar: .girlLongHair),
            LobbyPlayer(name: "سلطان", isMe: true, isReady: true, avatar: .boyShemagh),
            LobbyPlayer(name: "نورة", isMe: false, isReady: true, avatar: .girlHijab),
            LobbyPlayer(name: "عبدالله", isMe: false, isReady: true, avatar: .boyGlasses),
            LobbyPlayer(name: "هيا", isMe: false, isReady: true, avatar: .girlHeadphones)
        ],
        explainerIndex: 0
    )
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}

// MARK: - The word card, face up (used when a guess is right)

struct TabooWordCard: View {
    let word: TabooWord

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("الكلمة كانت")
                    .font(GroupTheme.caption)
                Text(word.word)
                    .font(GroupTheme.largeTitle.weight(.bold))
            }
            .foregroundStyle(GroupTheme.background)
            .frame(maxWidth: .infinity)
            .frame(height: 88)

            VStack(alignment: .leading, spacing: 10) {
                Text("الممنوعة:")
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.forbidden)
                ChipsFlow(spacing: 8) {
                    ForEach(word.forbidden, id: \.self) { ForbiddenChip(text: $0) }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(GroupTheme.padding)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background {
            VStack(spacing: 0) {
                GroupTheme.highlight.frame(height: 88)
                GroupTheme.wordCard
            }
        }
        .clipShape(.rect(cornerRadius: GroupTheme.radiusSheet))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusSheet)
                .strokeBorder(GroupTheme.border, lineWidth: 4)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("الكلمة كانت \(word.word). الممنوعة: \(word.forbidden.joined(separator: "، "))")
    }
}
