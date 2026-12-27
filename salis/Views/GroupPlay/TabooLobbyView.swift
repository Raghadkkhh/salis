//
//  TabooLobbyView.swift
//  salis
//
//  10-A: the waiting room of "قول بس لا تقول" before the game starts.
//  Uses sample players for now; Game Center will fill them later.
//

import SwiftUI

// MARK: - Model (sample data until Game Center is connected)

struct LobbyPlayer: Identifiable {
    let id = UUID()
    let name: String
    let isMe: Bool
    let isReady: Bool
    let avatar: Avatar
}

// MARK: - Room code

enum RoomCode {
    /// A random 4-digit code (1000 to 9999), written in Arabic digits, e.g. ٤٨٢٧.
    static func make() -> String {
        let number = Int.random(in: 1000...9999)
        let arabicDigits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(String(number).map { arabicDigits[Int(String($0))!] })
    }
}

// MARK: - Screen

struct TabooLobbyView: View {

    /// The room code. Leave it nil when this person creates the room: a new random code is made.
    /// Pass the code when they join someone else's room.
    var roomCode: String?
    /// true: I made the room, so I see "انطلق". false: I joined, so I wait for the host.
    var isHost: Bool
    @State private var newRoomCode = RoomCode.make()
    @State private var isMicOn = false
    var players: [LobbyPlayer]
    var maxPlayers: Int

    var onBack: () -> Void
    var onInvite: () -> Void
    var onStart: () -> Void

    init(roomCode: String? = nil,
         isHost: Bool = true,
         players: [LobbyPlayer] = [
            LobbyPlayer(name: "ريم", isMe: true, isReady: true, avatar: .girlLongHair),
            LobbyPlayer(name: "سلطان", isMe: false, isReady: true, avatar: .boyShemagh),
            LobbyPlayer(name: "نورة", isMe: false, isReady: false, avatar: .girlHijab)
         ],
         maxPlayers: Int = 6,
         onBack: @escaping () -> Void = {},
         onInvite: @escaping () -> Void = {},
         onStart: @escaping () -> Void = {}) {
        self.roomCode = roomCode
        self.isHost = isHost
        self.players = players
        self.maxPlayers = maxPlayers
        self.onBack = onBack
        self.onInvite = onInvite
        self.onStart = onStart
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: GroupTheme.gutter), count: 3)

    /// People who joined while I wait (by the invite or the room code).
    /// For now they come at random; Game Center will send the real ones.
    @State private var joined: [LobbyPlayer] = []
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
        .task { await pretendPeopleJoin() }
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
        }
        .padding(GroupTheme.padding)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(GroupTheme.modal, in: .rect(cornerRadius: GroupTheme.radiusCard))
    }

    // MARK: Players grid

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: GroupTheme.gutter) {
            HStack {
                Text("اللاعبين")
                    .font(.system(size: 15, weight: .bold))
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
                    PlayerSlot(player: player)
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

    @ViewBuilder
    private var startButton: some View {
        if isHost {
            hostStartButton
        } else {
            HStack(spacing: 8) {
                ProgressView()
                    .tint(GroupTheme.textHint)
                Text("ننتظر صاحب الغرفة يبدأ")
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.textHint)
            }
            .frame(maxWidth: .infinity)
            .frame(height: GroupTheme.mainButtonHeight)
            .background(GroupTheme.card2, in: .rect(cornerRadius: GroupTheme.radiusButton))
        }
    }

    private var hostStartButton: some View {
        Button(action: onStart) {
            Text("انطلق")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(GroupTheme.buttonText)
                .frame(maxWidth: .infinity)
                .frame(height: GroupTheme.mainButtonHeight)
                .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
        }
    }
}

// MARK: - Background (gradient + soft glows, no stars)

struct GroupBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: GroupTheme.glowTop, location: 0),
                    .init(color: GroupTheme.background, location: 0.45),
                    .init(color: GroupTheme.glowBottom, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            Circle().fill(GroupTheme.highlight.opacity(0.35))
                .frame(width: 260).blur(radius: 120)
                .offset(x: -140, y: -300)
            Circle().fill(GroupTheme.indigo.opacity(0.6))
                .frame(width: 300).blur(radius: 140)
                .offset(x: 160, y: 120)
            Circle().fill(GroupTheme.button.opacity(0.18))
                .frame(width: 220).blur(radius: 120)
                .offset(x: -120, y: 380)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Icon button (style guide 06)

struct IconButton: View {
    let systemName: String
    var iconSize: CGFloat = GroupTheme.iconSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                // Same as the back button in the solo games (style guide: 20pt, Indigo50)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(GroupTheme.textOnCard)
                .frame(width: GroupTheme.iconButtonSize, height: GroupTheme.iconButtonSize)
                .background(GroupTheme.iconButtonFill, in: Circle())
                .frame(width: GroupTheme.minTouchSize, height: GroupTheme.minTouchSize)
                .contentShape(Rectangle())
        }
    }
}

// MARK: - Player slots

private struct PlayerSlot: View {
    let player: LobbyPlayer

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                PlayerAvatar(avatar: player.avatar, size: 48)
                if player.isReady {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(GroupTheme.background)
                        .frame(width: 24, height: 24)
                        .background(GroupTheme.highlight, in: Circle())
                        .padding(2)
                        .background(GroupTheme.card, in: Circle())
                        .offset(x: -8, y: 6)
                }
            }
            .environment(\.layoutDirection, .leftToRight) // keep the badge on the left, as in the design
            Text(player.isMe ? "\(player.name) (أنت)" : player.name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GroupTheme.text)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
        .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .strokeBorder(player.isReady ? GroupTheme.highlight : GroupTheme.border,
                              lineWidth: player.isReady ? GroupTheme.selectedBorderWidth : GroupTheme.borderWidth)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(player.isReady ? "\(player.name)، جاهز" : "\(player.name)، ينتظر")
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
                    .font(.system(size: 13, weight: .semibold))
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
            Text(text)
                .font(.system(size: 13, weight: .semibold))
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

// MARK: - Cards illustration (two cream cards with "?")

struct CardsIllustration: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(GroupTheme.button)
                .frame(width: 56, height: 72)
                .rotationEffect(.degrees(6))
                .offset(x: 8)
            RoundedRectangle(cornerRadius: 8)
                .fill(GroupTheme.cream)
                .frame(width: 56, height: 72)
                .rotationEffect(.degrees(-4))
                .overlay(
                    Text("؟")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(GroupTheme.background)
                        .rotationEffect(.degrees(-4))
                )
        }
        .frame(width: 80, height: 84)
        .environment(\.layoutDirection, .leftToRight) // keep the yellow card behind on the right
        .accessibilityHidden(true)
    }
}

// MARK: - Preview

#Preview {
    TabooLobbyView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
