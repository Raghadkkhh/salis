//
//  TabooMyTurnView.swift
//  salis
//
//  10-B: "قول بس لا تقول" when it is my turn to explain the word.
//  Uses sample players and sample words for now; Game Center and CloudKit will fill them later.
//

import SwiftUI
import AVFAudio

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
    /// Players who turned their mic off (a small badge on their picture).
    var mutedIDs: Set<UUID>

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
         mutedIDs: Set<UUID> = []) {
        self.players = players
        self.words = words
        self.startScore = startScore
        self.totalSeconds = totalSeconds
        self.onExit = onExit
        self.onGuessed = onGuessed
        self.onTimeUp = onTimeUp
        self.mutedIDs = mutedIDs
    }

    @State private var secondsLeft = 180
    @State private var score = 0
    @State private var wordIndex = 0
    @State private var selectedID: UUID?
    @State private var pendingGuess: Task<Void, Never>?
    @State private var isMicOn = GameCenterSession.shared.isMicOn   // same as the last screen
    @State private var showExitAlert = false
    @State private var showMicAlert = false
    @Environment(\.openURL) private var openURL
    @State private var points: [UUID: Int] = [:]   // words each player guessed in this turn
    @State private var lastScorer: UUID?
    @State private var burst = 0                    // changes each time someone scores, replays "+١"

    private var guessers: [LobbyPlayer] { players.filter { !$0.isMe } }
    private var current: TabooWord { words[wordIndex % max(words.count, 1)] }
    private var isTimeUp: Bool { secondsLeft == 0 }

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
        .onChange(of: isMicOn) { _, on in GameCenterSession.shared.setMicOn(on) }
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
                        .overlay(alignment: .bottomTrailing) {
                            if isMuted(player) {
                                MicOffBadge().offset(x: 4, y: 4)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    Text(player.name)
                        .font(GroupTheme.caption)
                        .foregroundStyle(player.isMe ? GroupTheme.button : GroupTheme.textOnCard)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.vertical, 2)   // room for marks above the line (e.g. الله)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(player.isMe
                                    ? "\(player.name)، يشرح الحين"
                                    : "\(player.name)، \(points[player.id] ?? 0) نقاط")
                .accessibilityValue(mutedIDs.contains(player.id) ? "المايك مقفل" : "")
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
            .frame(height: 76)

            VStack(alignment: .leading, spacing: 10) {
                Text("لا تقول:")
                    .font(GroupTheme.caption.weight(.semibold))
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
                GroupTheme.highlight.frame(height: 76)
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
            if !isMicOn && !isTimeUp {
                micOffWarning
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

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

    private func isMuted(_ player: LobbyPlayer) -> Bool {
        // Only on the others: my own mic shows on my big mic button.
        !player.isMe && mutedIDs.contains(player.id)
    }

    /// When it's my turn and my mic is off, nobody hears me: say so (tap = turn it on).
    private var micOffWarning: some View {
        Button { Task { await micTapped() } } label: {
            HStack(spacing: 8) {
                Image(systemName: "mic.slash.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("مايكك مقفل، شغّله عشان يسمعونك")
                    .font(GroupTheme.caption.weight(.semibold))
            }
            .foregroundStyle(GroupTheme.buttonText)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .background(GroupTheme.highlight, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("يشغّل المايك")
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
        // because asking without it makes the app quit. Previews can't ask either.
        let hasMicText = Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        guard hasMicText, !isPreview else {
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
        onTimeUp()   // the game shows "وقت النقاش" next, then a random player explains
    }
}

// MARK: - Guesser tile

private struct GuesserTile: View {
    let player: LobbyPlayer
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // Avatar and name side by side (not stacked), so the tiles are short and the
            // names show above the mic and "غيّر الكلمة" on every phone.
            HStack(spacing: 8) {
                PlayerAvatar(avatar: player.avatar, size: 36)
                Text(player.name)
                    .font(GroupTheme.caption)
                    .foregroundStyle(isSelected ? GroupTheme.background : GroupTheme.textOnCard)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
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
