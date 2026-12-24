//
//  TabooMyTurnView.swift
//  salis
//
//  10-B: "قول بس لا تقول" when it is my turn to explain the word.
//  Uses sample players and sample words for now; Game Center and CloudKit will fill them later.
//

import SwiftUI
import AVFAudio

// MARK: - Word card model (sample data until CloudKit TabooCard is connected)

struct TabooWord: Identifiable {
    let id = UUID()
    let word: String
    let forbidden: [String]
}

// MARK: - Screen

struct TabooMyTurnView: View {

    /// Everyone in the room. The one with isMe is explaining now.
    var players: [LobbyPlayer]
    var words: [TabooWord]
    var startScore: Int
    var totalSeconds: Int   // 3 minutes for each turn

    /// Called when I leave from the exit dialog. Should open the result screen (10-E).
    var onExit: () -> Void
    /// Called when I pick the player who guessed the word.
    var onGuessed: (LobbyPlayer, TabooWord) -> Void
    var onTimeUp: () -> Void
    /// Called when I tap "عط الدور" after my time ends. Gives the next player (nil if no one).
    var onPassTurn: (LobbyPlayer?) -> Void
    /// Who can explain next (players who haven't had a turn yet). nil: everyone after me.
    var nextChoices: [LobbyPlayer]?

    init(players: [LobbyPlayer] = [
        LobbyPlayer(name: "ريم", isMe: true, isReady: true, avatar: .girlLongHair),
        LobbyPlayer(name: "سلطان", isMe: false, isReady: true, avatar: .boyShemagh),
        LobbyPlayer(name: "نورة", isMe: false, isReady: true, avatar: .girlHijab),
        LobbyPlayer(name: "عبدالله", isMe: false, isReady: true, avatar: .boyGlasses),
        LobbyPlayer(name: "هيا", isMe: false, isReady: true, avatar: .girlHeadphones)
    ],
         words: [TabooWord] = [
        TabooWord(word: "قهوة", forbidden: ["فنجان", "بُن", "صباح", "كافيين", "حليب"]),
        TabooWord(word: "مطر", forbidden: ["غيم", "شتاء", "مظلة", "ماء", "سماء"]),
        TabooWord(word: "جمل", forbidden: ["صحراء", "سنام", "ناقة", "بعير", "حليب"]),
        TabooWord(word: "مكتبة", forbidden: ["كتب", "قراءة", "رفوف", "هدوء", "استعارة"])
    ],
         startScore: Int = 0,
         totalSeconds: Int = 180,
         onExit: @escaping () -> Void = {},
         onGuessed: @escaping (LobbyPlayer, TabooWord) -> Void = { _, _ in },
         onTimeUp: @escaping () -> Void = {},
         onPassTurn: @escaping (LobbyPlayer?) -> Void = { _ in },
         nextChoices: [LobbyPlayer]? = nil) {
        self.players = players
        self.words = words
        self.startScore = startScore
        self.totalSeconds = totalSeconds
        self.onExit = onExit
        self.onGuessed = onGuessed
        self.onTimeUp = onTimeUp
        self.onPassTurn = onPassTurn
        self.nextChoices = nextChoices
    }

    @State private var secondsLeft = 180
    @State private var score = 0
    @State private var wordIndex = 0
    @State private var selectedID: UUID?
    @State private var pendingGuess: Task<Void, Never>?
    @State private var isMicOn = false
    @State private var showExitAlert = false
    @State private var showMicAlert = false
    @Environment(\.openURL) private var openURL
    @State private var points: [UUID: Int] = [:]   // words each player guessed in this turn
    @State private var lastScorer: UUID?
    @State private var burst = 0                    // changes each time someone scores, replays "+١"
    @State private var showPassTurn = false
    @State private var chosenNextID: UUID?

    private var guessers: [LobbyPlayer] { players.filter { !$0.isMe } }
    private var current: TabooWord { words[wordIndex % max(words.count, 1)] }
    private var isTimeUp: Bool { secondsLeft == 0 }

    /// The player after me in the room order (wraps around to the start).
    /// The players I can give the turn to, in room order starting after me.
    private var choices: [LobbyPlayer] {
        if let nextChoices { return nextChoices }
        guard let me = players.firstIndex(where: \.isMe) else { return [] }
        return (1..<players.count).map { players[(me + $0) % players.count] }
    }

    /// The one I picked, or the first choice.
    private var chosenNext: LobbyPlayer? {
        choices.first { $0.id == chosenNextID } ?? choices.first
    }

    private var nextPlayer: LobbyPlayer? {
        guard let me = players.firstIndex(where: \.isMe), players.count > 1 else { return nil }
        return players[(me + 1) % players.count]
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: GroupTheme.padding) {
                        playersRow
                        scoreCard
                        wordCard
                        guessSection
                    }
                    .padding(.top, GroupTheme.gutter)
                    .padding(.bottom, GroupTheme.padding)
                }
                .scrollIndicators(.hidden)

                bottomBar
            }
            .padding(.horizontal, GroupTheme.margin)

            if showPassTurn {
                passTurnPanel
                    .transition(.opacity)
            }

            // 10-D: exit dialog
            if showExitAlert {
                GroupExitDialog(
                    onStay: { withAnimation(.easeOut(duration: 0.2)) { showExitAlert = false } },
                    onLeave: {
                        showExitAlert = false
                        onExit()   // goes to the result screen (10-E) when we connect the screens
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .task { await runTimer() }
        .onAppear {
            // Mic is on only if the person already allowed it. We ask the first time they tap it.
            isMicOn = AVAudioApplication.shared.recordPermission == .granted
        }
        .alert("المايك مقفل", isPresented: $showMicAlert) {
            Button("مو الحين", role: .cancel) {}
            Button("افتح الإعدادات") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        } message: {
            Text("عشان يسمعونك وأنت تشرح، شغّل المايك لسَلس من الإعدادات.")
        }
    }

    // MARK: Header: exit button + title

    private var header: some View {
        ZStack {
            Text("دورك")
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

    // MARK: Players row (the one explaining has a yellow ring)

    private var playersRow: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(players) { player in
                VStack(spacing: 6) {
                    PlayerAvatar(avatar: player.avatar, size: 48)
                        .padding(3)
                        .overlay(
                            Circle().strokeBorder(player.isMe ? GroupTheme.button : .clear, lineWidth: 3)
                        )
                        .overlay(alignment: .bottomLeading) {
                            if let count = points[player.id], count > 0 {
                                PointsBadge(count: count)
                                    .offset(x: -4, y: 4)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .overlay(alignment: .top) {
                            if lastScorer == player.id {
                                PlusOneBurst()
                                    .id(burst)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    Text(player.name)
                        .font(GroupTheme.caption)
                        .foregroundStyle(player.isMe ? GroupTheme.button : GroupTheme.textOnCard)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(player.isMe
                                    ? "\(player.name)، يشرح الحين"
                                    : "\(player.name)، \(points[player.id] ?? 0) نقاط")
            }
        }
    }

    // MARK: Score + timer

    private var scoreCard: some View {
        HStack(spacing: GroupTheme.gutter) {
            HStack(spacing: 8) {
                Text(RoomCode.arabicDigits(String(score)))
                    .font(GroupTheme.title)
                    .foregroundStyle(GroupTheme.text)
                    .contentTransition(.numericText())
                Text("\(Self.wordsWord(score)) خمّنوها من شرحك")
                    .font(GroupTheme.secondary.weight(.bold))
                    .foregroundStyle(GroupTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Rectangle()
                .fill(GroupTheme.border)
                .frame(width: 1, height: 44)
            TimerRing(secondsLeft: secondsLeft, totalSeconds: totalSeconds)
                // Haptics (team rule): a point = .success, "time almost up" = .warning
                .sensoryFeedback(.success, trigger: score) { old, new in new > old }
                .countdownHaptics(secondsLeft: secondsLeft)
        }
        .padding(.horizontal, GroupTheme.padding + 4)
        .frame(height: 76)
        .background(GroupTheme.modal, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .strokeBorder(GroupTheme.glowTop, lineWidth: GroupTheme.borderWidth)
        )
    }

    // MARK: Word card (one piece: coral top, light bottom, thick border)

    private var wordCard: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("اشرح هالكلمة")
                    .font(GroupTheme.caption)
                Text(current.word)
                    .font(GroupTheme.largeTitle.weight(.bold))
            }
            .foregroundStyle(GroupTheme.background)
            .frame(maxWidth: .infinity)
            .frame(height: 88)

            VStack(alignment: .leading, spacing: 10) {
                Text("لا تقول:")
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.forbidden)
                ChipsFlow(spacing: 8) {
                    ForEach(current.forbidden, id: \.self) { ForbiddenChip(text: $0) }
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
        .id(current.id)
        .transition(.asymmetric(insertion: .scale(scale: 0.95).combined(with: .opacity),
                                removal: .opacity))
        .opacity(isTimeUp ? 0.5 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("اشرح كلمة \(current.word). لا تقول: \(current.forbidden.joined(separator: "، "))")
    }

    // MARK: Who guessed it? (tap a player: +1 for them, then the next word)

    private var guessSection: some View {
        VStack(spacing: GroupTheme.gutter) {
            VStack(spacing: 4) {
                Text(isTimeUp ? "انتهى الوقت" : "أحد خمّنها؟")
                    .font(GroupTheme.subtitle.weight(.semibold))
                    .foregroundStyle(isTimeUp ? GroupTheme.highlight : GroupTheme.text)
                Text(hintText)
                    .font(GroupTheme.caption)
                    .foregroundStyle(selectedID == nil ? GroupTheme.textHint : GroupTheme.button)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(guessers) { player in
                    GuesserTile(player: player, isSelected: player.id == selectedID) {
                        choose(player)
                    }
                    .disabled(isTimeUp)
                }
            }
            .padding(.top, 8)
            .opacity(isTimeUp ? 0.5 : 1)
        }
    }

    private var hintText: String {
        if isTimeUp { return "خلص دورك، شوف النتيجة" }
        if let player = guessers.first(where: { $0.id == selectedID }) {
            return "+١ ل\(player.name)"
        }
        return "اختار اللاعب اللي خمّن «\(current.word)»"
    }

    // MARK: Bottom bar: change word + mic

    private var bottomBar: some View {
        VStack(spacing: GroupTheme.gutter) {
            Button(action: nextWord) {
                Text("غيّر الكلمة")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.secondaryButtonHeight)
                    .background(GroupTheme.indigo, in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
            .disabled(isTimeUp || selectedID != nil)
            .opacity(isTimeUp ? 0.5 : 1)

            micButton
        }
        .padding(.top, 8)
    }

    private var micButton: some View {
        Button { Task { await micTapped() } } label: {
            Image(systemName: isMicOn ? "mic.fill" : "mic.slash.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(GroupTheme.background)
                .frame(width: 64, height: 64)
                .background(GroupTheme.button.opacity(isMicOn ? 1 : 0.5), in: Circle())
                .padding(5)
                .background(GroupTheme.button.opacity(0.18), in: Circle())
        }
        .accessibilityLabel(isMicOn ? "المايك شغّال" : "المايك مقفل")
    }

    // MARK: Arabic counting (كلمة، كلمتين، ٣ كلمات، ١١ كلمة)

    /// The word alone, for when the number is shown beside it.
    static func wordsWord(_ n: Int) -> String {
        switch n {
        case 1: "كلمة"
        case 2: "كلمتين"
        case 3...10: "كلمات"
        default: n == 0 ? "كلمات" : "كلمة"
        }
    }

    /// The number with the word, for a sentence.
    static func wordsPhrase(_ n: Int) -> String {
        switch n {
        case 1: "كلمة وحدة"
        case 2: "كلمتين"
        default: "\(RoomCode.arabicDigits(String(n))) \(wordsWord(n))"
        }
    }

    // MARK: Actions

    /// Asks for the mic the first time it is used, not when the app opens.
    private func micTapped() async {
        // Until the project has the mic permission text (Info tab), just switch the look,
        // because asking without it makes the app quit.
        guard Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil else {
            isMicOn.toggle()
            return
        }
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            isMicOn.toggle()
        case .undetermined:
            isMicOn = await AVAudioApplication.requestRecordPermission()
        default:
            showMicAlert = true
        }
    }

    private func choose(_ player: LobbyPlayer) {
        // Tapping the same player again cancels the pick
        if selectedID == player.id {
            pendingGuess?.cancel()
            withAnimation(.easeOut(duration: 0.2)) { selectedID = nil }
            return
        }
        pendingGuess?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { selectedID = player.id }

        // After a short moment: count the point, clear the pick, show the next word
        pendingGuess = Task {
            try? await Task.sleep(for: .seconds(0.8))
            guard !Task.isCancelled else { return }
            onGuessed(player, current)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                score += 1
                points[player.id, default: 0] += 1
                lastScorer = player.id
                burst += 1
                selectedID = nil
            }
            nextWord()
        }
    }

    private func nextWord() {
        withAnimation(.easeOut(duration: 0.3)) {
            wordIndex += 1
        }
    }

    private func runTimer() async {
        secondsLeft = totalSeconds
        score = startScore
        while secondsLeft > 0 {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            secondsLeft -= 1
        }
        pendingGuess?.cancel()
        selectedID = nil
        onTimeUp()
        try? await Task.sleep(for: .seconds(0.8))
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { showPassTurn = true }
    }

    // MARK: Time is up: pass the turn to the next player

    private var passTurnPanel: some View {
        ZStack(alignment: .bottom) {
            GroupTheme.dim
                .ignoresSafeArea()

            VStack(spacing: GroupTheme.padding) {
                Capsule()
                    .fill(GroupTheme.textHint.opacity(0.5))
                    .frame(width: 36, height: 5)

                VStack(spacing: 6) {
                    Text("خلص وقتك!")
                        .font(GroupTheme.title.weight(.bold))
                        .foregroundStyle(GroupTheme.text)
                    Text(score == 0
                         ? "ما أحد خمّن كلمة هالمرة"
                         : "خمّنوا \(Self.wordsPhrase(score)) من شرحك")
                        .font(GroupTheme.body)
                        .foregroundStyle(GroupTheme.textSecondary)
                }

                HStack(alignment: .top, spacing: 0) {
                    ForEach(guessers) { player in
                        VStack(spacing: 6) {
                            PlayerAvatar(avatar: player.avatar, size: 40)
                            Text(player.name)
                                .font(GroupTheme.caption)
                                .foregroundStyle(GroupTheme.textOnCard)
                                .lineLimit(1)
                            Text((points[player.id] ?? 0) > 0
                                 ? "+\(RoomCode.arabicDigits(String(points[player.id] ?? 0)))"
                                 : "—")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle((points[player.id] ?? 0) > 0 ? GroupTheme.button : GroupTheme.textHint)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.vertical, GroupTheme.gutter)
                .background(GroupTheme.card2, in: .rect(cornerRadius: GroupTheme.radiusCard))

                // Who explains next? (only players who haven't had a turn)
                if choices.count > 1 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("مين يشرح بعدك؟")
                            .font(GroupTheme.secondary.weight(.semibold))
                            .foregroundStyle(GroupTheme.text)
                        HStack(spacing: GroupTheme.gutter) {
                            ForEach(choices) { player in
                                let isOn = player.id == chosenNext?.id
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        chosenNextID = player.id
                                    }
                                } label: {
                                    VStack(spacing: 4) {
                                        PlayerAvatar(avatar: player.avatar, size: 40)
                                            .padding(3)
                                            .overlay(Circle().strokeBorder(isOn ? GroupTheme.button : .clear,
                                                                           lineWidth: 3))
                                        Text(player.name)
                                            .font(GroupTheme.caption)
                                            .foregroundStyle(isOn ? GroupTheme.button : GroupTheme.textOnCard)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .sensoryFeedback(.selection, trigger: chosenNextID) { _, new in new == player.id }
                                .accessibilityLabel(player.name)
                                .accessibilityAddTraits(isOn ? .isSelected : [])
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    onPassTurn(chosenNext)
                } label: {
                    Text(chosenNext.map { "عط الدور ل\($0.name)" } ?? "خلّص اللعبة")
                        .font(GroupTheme.buttonFont)
                        .foregroundStyle(GroupTheme.buttonText)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.mainButtonHeight)
                        .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
                }
            }
            .padding(.top, 10)
            .padding(.horizontal, GroupTheme.margin)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
            .background(GroupTheme.modal,
                        in: UnevenRoundedRectangle(topLeadingRadius: GroupTheme.radiusSheet,
                                                   topTrailingRadius: GroupTheme.radiusSheet))
            .transition(.move(edge: .bottom))
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Timer ring (coral, empties as time goes, beats in the last 10 seconds)

struct TimerRing: View {
    let secondsLeft: Int
    let totalSeconds: Int

    @State private var beat = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: CGFloat {
        totalSeconds > 0 ? CGFloat(secondsLeft) / CGFloat(totalSeconds) : 0
    }
    private var isUrgent: Bool { secondsLeft <= 10 && secondsLeft > 0 }

    private var timeText: String {
        if secondsLeft == 0 { return "انتهى" }
        let minutes = RoomCode.arabicDigits(String(secondsLeft / 60))
        let seconds = RoomCode.arabicDigits(String(format: "%02d", secondsLeft % 60))
        return "\(minutes):\(seconds)"
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(GroupTheme.background, lineWidth: 5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(GroupTheme.highlight, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: secondsLeft)
            VStack(spacing: 0) {
                Text(timeText)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(isUrgent || secondsLeft == 0 ? GroupTheme.highlight : GroupTheme.text)
                    .monospacedDigit()
                if secondsLeft > 0 {
                    Text("باقي")
                        .font(.system(size: 11))
                        .foregroundStyle(GroupTheme.textHint)
                }
            }
        }
        .frame(width: 56, height: 56)
        .scaleEffect(beat ? 1.15 : 1)
        .rotationEffect(.degrees(beat ? -6 : 0))
        .environment(\.layoutDirection, .leftToRight)
        .onChange(of: secondsLeft) { _, _ in
            guard isUrgent, !reduceMotion else { return }
            beat = true
            withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { beat = false }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(secondsLeft == 0
                            ? "انتهى الوقت"
                            : "باقي \(secondsLeft / 60) دقيقة و\(secondsLeft % 60) ثانية")
    }
}

// MARK: - Points badge (how many words this player guessed)

struct PointsBadge: View {
    let count: Int

    var body: some View {
        Text(RoomCode.arabicDigits(String(count)))
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(GroupTheme.background)
            .contentTransition(.numericText())
            .frame(minWidth: 20, minHeight: 20)
            .padding(.horizontal, 2)
            .background(GroupTheme.button, in: Capsule())
            .overlay(Capsule().strokeBorder(GroupTheme.background, lineWidth: 2))
    }
}

// MARK: - "+١" that floats up and fades

struct PlusOneBurst: View {
    @State private var go = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text("+١")
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(GroupTheme.button)
            .scaleEffect(go ? 1.2 : 0.8)
            .offset(y: go ? -30 : -6)
            .opacity(go ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(.easeOut(duration: reduceMotion ? 0.3 : 1.0)) { go = true }
            }
    }
}

// MARK: - Forbidden word chip

struct ForbiddenChip: View {
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.background)
            Image(systemName: "nosign")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(GroupTheme.button)
        }
        .padding(.horizontal, 10)
        .frame(height: 24)
        .background(Color.white, in: Capsule())
        .overlay(Capsule().strokeBorder(GroupTheme.chipBorder, lineWidth: GroupTheme.borderWidth))
    }
}

// MARK: - Guesser tile

private struct GuesserTile: View {
    let player: LobbyPlayer
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                PlayerAvatar(avatar: player.avatar, size: 40)
                Text(player.name)
                    .font(GroupTheme.caption)
                    .foregroundStyle(isSelected ? GroupTheme.background : GroupTheme.textOnCard)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 84)
            .background(isSelected ? GroupTheme.peach : GroupTheme.modal,
                        in: .rect(cornerRadius: GroupTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                    .strokeBorder(isSelected ? GroupTheme.button : .clear,
                                  lineWidth: GroupTheme.selectedBorderWidth)
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(GroupTheme.background)
                        .frame(width: 24, height: 24)
                        .background(GroupTheme.button, in: Circle())
                        .offset(x: 8, y: -8)
                        .environment(\.layoutDirection, .leftToRight)
                }
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected) { _, new in new }   // tap on who guessed
        .accessibilityLabel(player.name)
        .accessibilityHint("يعطيه نقطة ويجيب كلمة جديدة")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Chips layout (wraps to a new line, rows centered)

struct ChipsFlow: Layout {
    var spacing: CGFloat = 8

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func rows(for width: CGFloat, _ subviews: Subviews) -> [Row] {
        var result: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = row.items.isEmpty ? size.width : size.width + spacing
            if row.width + extra > width, !row.items.isEmpty {
                result.append(row)
                row = Row(items: [index], width: size.width, height: size.height)
            } else {
                row.items.append(index)
                row.width += extra
                row.height = max(row.height, size.height)
            }
        }
        if !row.items.isEmpty { result.append(row) }
        return result
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let all = rows(for: width, subviews)
        let height = all.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(all.count - 1, 0))
        return CGSize(width: proposal.width ?? (all.map(\.width).max() ?? 0), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: bounds.width, subviews) {
            var x = bounds.minX + (bounds.width - row.width) / 2
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }
}

// MARK: - Previews

#Preview("دورك") {
    TabooMyTurnView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

#Preview("آخر ١٥ ثانية") {
    TabooMyTurnView(totalSeconds: 15)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
