//
//  TabooLobbyView.swift
//  salis
//
//  10-A: the waiting room of "قول بس لا تقول" before the game starts.
//  Uses sample players for now; Game Center will fill them later.
//

import SwiftUI

// MARK: - Screen

struct TabooLobbyView: View {

    /// The room code. Leave it nil when this person creates the room: a new random code is made.
    /// Pass the code when they join someone else's room.
    var roomCode: String?
    /// true: I made the room, so I see "انطلق". false: I joined, so I wait for the host.
    var isHost: Bool
    @State private var newRoomCode = RoomCode.make()
    @State private var isMicOn = GameCenterSession.shared.isMicOn   // same as the last screen
    var players: [LobbyPlayer]
    var maxPlayers: Int
    /// Sample people arrive every few seconds. Off when Game Center brings the real ones.
    var samplesJoin: Bool = true

    var onBack: () -> Void
    var onStart: () -> Void

    init(roomCode: String? = nil,
         isHost: Bool = true,
         players: [LobbyPlayer] = [
            LobbyPlayer(name: "ريم", isMe: true, isReady: true, avatar: .girlLongHair),
            LobbyPlayer(name: "سلطان", isMe: false, isReady: true, avatar: .boyShemagh),
            LobbyPlayer(name: "نورة", isMe: false, isReady: true, avatar: .girlHijab)
         ],
         maxPlayers: Int = 6,
         samplesJoin: Bool = true,
         onBack: @escaping () -> Void = {},
         onStart: @escaping () -> Void = {}) {
        self.roomCode = roomCode
        self.isHost = isHost
        self.players = players
        self.maxPlayers = maxPlayers
        self.samplesJoin = samplesJoin
        self.onBack = onBack
        self.onStart = onStart
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: GroupTheme.gutter), count: 3)

    /// People who joined while I wait (by the invite or the room code).
    /// For now they come at random; Game Center will send the real ones.
    @State private var joined: [LobbyPlayer] = []
    /// Who is talking now (real rooms): their card gets the yellow border.
    @State private var speakingIDs: Set<UUID> = []
    private var everyone: [LobbyPlayer] { players + joined }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.top, 8)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        gameCard
                        playersSection
                        rulesRow
                    }
                    .padding(.top, 24)
                }
                .scrollIndicators(.hidden)

                // Start (or waiting) + a small mic so everyone can mute or unmute
                HStack(spacing: GroupTheme.gutter) {
                    startButton
                    GroupMicButton(isOn: $isMicOn)
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, GroupTheme.margin)
        }
        .task { if samplesJoin { await pretendPeopleJoin() } }
        .task {
            guard !samplesJoin else { return }
            while !Task.isCancelled {
                let now = GameCenterSession.shared.speakingIDs()
                if now != speakingIDs { withAnimation(.easeOut(duration: 0.15)) { speakingIDs = now } }
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    /// For now: someone joins every few seconds until the room is full.
    private func pretendPeopleJoin() async {
        let comers: [(String, Avatar)] = [("عبدالله", .boyGlasses), ("هيا", .girlHeadphones), ("ماجد", .boyHoodie)]
        for (name, avatar) in comers {
            try? await Task.sleep(for: .seconds(Double.random(in: 4...7)))
            if Task.isCancelled || everyone.count >= maxPlayers { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                joined.append(LobbyPlayer(name: name, isMe: false, isReady: true, avatar: avatar))
            }
        }
    }

    // MARK: Header: back button + room code

    private var header: some View {
        HStack {
            IconButton(systemName: "chevron.backward", action: onBack)
            Spacer()
            Text("رمز الغرفة \(shownCode)")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textSecondary)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(GroupTheme.card2, in: Capsule())
        }
    }

    // MARK: Game card

    private var gameCard: some View {
        HStack(spacing: GroupTheme.padding) {
            VStack(alignment: .leading, spacing: 6) {
                Text("قول بس لا تقول")
                    .font(GroupTheme.title.weight(.bold))
                    .foregroundStyle(GroupTheme.text)
                Text("اشرح الكلمة لفريقك بدون الكلمات الممنوعة")
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            CardsIllustration()
                .accessibilityHidden(true)   // decoration
        }
        .padding(GroupTheme.padding)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(GroupTheme.modal, in: .rect(cornerRadius: GroupTheme.radiusCard))
        // ♿ VoiceOver reads the title and the line under it together
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Players grid

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: GroupTheme.gutter) {
            HStack {
                Text("اللاعبين")
                    .font(.system(.subheadline, weight: .bold))   // 15, grows with Dynamic Type
                    .foregroundStyle(GroupTheme.text)
                Spacer()
                Text(countText)
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.textSecondary)
                    .contentTransition(.numericText())
            }

            // Only the people in the room, then one "ادعُ صديق" after them.
            // Whoever joins takes its place and it moves on; at 6 it goes away.
            LazyVGrid(columns: columns, spacing: GroupTheme.gutter) {
                ForEach(everyone) { player in
                    PlayerSlot(player: player, isSpeaking: speakingIDs.contains(player.id),
                               isMuted: !samplesJoin && !player.isMe
                                   && GameCenterSession.shared.mutedIDs.contains(player.id))
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
                if everyone.count < maxPlayers {
                    InviteSlot(message: inviteMessage)
                }
            }
        }
    }

    private var shownCode: String { roomCode ?? newRoomCode }

    /// The text sent with the iOS share sheet (WhatsApp, Messages, ...).
    private var inviteMessage: String {
        "تعال العب معي «قول بس لا تقول» في سَلس 🎙️\nرمز الغرفة: \(shownCode)"
    }

    /// "٣ من ٦"
    private var countText: String {
        let now = RoomCode.arabicDigits(String(everyone.count))
        let most = RoomCode.arabicDigits(String(maxPlayers))
        return "\(now) من \(most)"
    }

    // MARK: Rules

    private var rulesRow: some View {
        HStack(alignment: .top, spacing: GroupTheme.gutter) {
            RuleItem(icon: .bubble, color: GroupTheme.textHint, text: "اشرح الكلمة بطريقتك")
            RuleItem(icon: .ban, color: GroupTheme.button, text: "تجنّب الكلمات الممنوعة")
            RuleItem(icon: .timer, color: GroupTheme.textHint, text: "عندك ٣ دقائق لكل دور")
        }
    }

    // MARK: Start button

    /// Joined by a number and nobody is there after 20 seconds (real rooms only).
    private var nobodyFound: Bool { !samplesJoin && GameCenterSession.shared.nobodyFound }

    @ViewBuilder
    private var startButton: some View {
        if isHost {
            hostStartButton
        } else {
            HStack(spacing: 8) {
                if !nobodyFound {
                    ProgressView()
                        .tint(GroupTheme.textHint)
                }
                Text(waitingText)
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.textHint)
            }
            .frame(maxWidth: .infinity)
            .frame(height: GroupTheme.mainButtonHeight)
            .background(GroupTheme.card2, in: .rect(cornerRadius: GroupTheme.radiusButton))
        }
    }

    /// Joining takes Game Center a few seconds (Apple's servers), so the player knows it isn't stuck.
    private var waitingText: String {
        if nobodyFound { return "ما لقينا أحد بهالرقم، الرقم صحيح؟" }
        if !samplesJoin && everyone.count < 2 { return "ندخلك الغرفة… ممكن تاخذ ثواني" }
        return "ننتظر صاحب الغرفة يبدأ"
    }

    /// The game needs at least 2 people: alone, "انطلق" is faded and does nothing.
    private var canStart: Bool { everyone.count >= 2 }

    private var hostStartButton: some View {
        Button(action: onStart) {
            Text("انطلق")
                .font(.system(.body, weight: .semibold))   // 17, grows with Dynamic Type
                .foregroundStyle(GroupTheme.buttonText.opacity(canStart ? 1 : 0.6))
                .frame(maxWidth: .infinity)
                .frame(height: GroupTheme.mainButtonHeight)
                .background(GroupTheme.button.opacity(canStart ? 1 : 0.35),
                            in: .rect(cornerRadius: GroupTheme.radiusButton))
                .animation(.easeOut(duration: 0.2), value: canStart)
        }
        .disabled(!canStart)
        .accessibilityHint(canStart ? "" : "ننتظر لاعب ثاني على الأقل")
    }
}

// MARK: - Player slots

private struct PlayerSlot: View {
    let player: LobbyPlayer
    var isSpeaking = false
    var isMuted = false   // mic off: a small mark on their picture (not on mine)

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                PlayerAvatar(avatar: player.avatar, size: 48)
                if player.isHost {   // a small crown: only on the host
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(GroupTheme.background)
                        .frame(width: 24, height: 24)
                        .background(GroupTheme.button, in: Circle())
                        .padding(2)
                        .background(GroupTheme.card, in: Circle())
                        .offset(x: -8, y: 6)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isMuted { MicOffBadge().offset(x: 4, y: 4) }
            }
            .environment(\.layoutDirection, .leftToRight) // keep the badge on the left, as in the design
            Text(player.isMe ? "\(player.name) (أنت)" : player.name)
                .font(.system(.footnote, weight: .semibold))   // 13, grows with Dynamic Type
                .foregroundStyle(GroupTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.8)                // long names shrink a little instead of cutting
                .padding(.vertical, 2)                  // room for marks above the line (e.g. الله)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
        .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .strokeBorder(isSpeaking ? GroupTheme.highlight : GroupTheme.border,
                              lineWidth: isSpeaking ? GroupTheme.selectedBorderWidth : GroupTheme.borderWidth)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(player.isHost ? "\(player.name)، صاحب الغرفة" : player.name)
        .accessibilityValue(isMuted ? "المايك مقفل" : (isSpeaking ? "يتكلم" : ""))
    }
}

private struct InviteSlot: View {
    let message: String

    var body: some View {
        // iOS share sheet: the friend gets the room code and types it in "ادخل رمز الغرفة"
        ShareLink(item: message) {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 18))
                    .foregroundStyle(GroupTheme.button)
                Text("ادعُ صديق")
                    .font(.system(.footnote, weight: .semibold))   // 13, grows with Dynamic Type
                    .foregroundStyle(GroupTheme.text)
            }
            .frame(maxWidth: .infinity, minHeight: 100)
            .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                    .strokeBorder(GroupTheme.button,
                                  style: StrokeStyle(lineWidth: GroupTheme.selectedBorderWidth, dash: [6, 4]))
            )
        }
    }
}

// MARK: - Rule item

private struct RuleItem: View {
    let icon: RuleIcon.Kind
    let color: Color
    let text: String

    var body: some View {
        VStack(spacing: 10) {
            RuleIcon(kind: icon)
                .stroke(color, style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                .frame(width: 20, height: 20)
                .frame(width: 40, height: 40)
                .background(GroupTheme.glowTop, in: .rect(cornerRadius: GroupTheme.radiusNumber))
                .accessibilityHidden(true)   // decoration: the text says it
            Text(text)
                .font(.system(.footnote, weight: .semibold))   // 13, grows with Dynamic Type
                .foregroundStyle(GroupTheme.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Rule icons (drawn from the design's 24×24 icons)

private struct RuleIcon: Shape {
    enum Kind { case bubble, ban, timer }
    let kind: Kind

    func path(in rect: CGRect) -> Path {
        let s = rect.width / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        switch kind {
        case .bubble:
            path.move(to: p(4, 5))
            path.addLine(to: p(20, 5))
            path.addLine(to: p(20, 16))
            path.addLine(to: p(9, 16))
            path.addLine(to: p(4, 20))
            path.closeSubpath()
        case .ban:
            path.addEllipse(in: CGRect(origin: p(3, 3), size: CGSize(width: 18 * s, height: 18 * s)))
            path.move(to: p(5.6, 5.6))
            path.addLine(to: p(18.4, 18.4))
        case .timer:
            path.addEllipse(in: CGRect(origin: p(4, 5), size: CGSize(width: 16 * s, height: 16 * s)))
            path.move(to: p(12, 9))
            path.addLine(to: p(12, 13))
            path.addLine(to: p(14, 15))
            path.move(to: p(9, 2))
            path.addLine(to: p(15, 2))
        }
        return path
    }
}

// MARK: - Preview

#Preview {
    TabooLobbyView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
