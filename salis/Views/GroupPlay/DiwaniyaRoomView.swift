//
//  DiwaniyaRoomView.swift
//  salis
//
//  DiwaniyaRoom (11-A). With "دور سالفة" on it shows DiwaniyaTopicView under the circle (11-B).
//  Everyone sits around the fire. Talking is free, not in turns: anyone can talk any time,
//  and whoever is talking right now has a yellow ring (more than one person can).
//  Everyone's mic is on by default. A small badge shows a mic that someone turned off.
//  For now it plays alone: people start and stop talking at random.
//  Later the mic level (and Game Center voice) will say who is really talking.
//

import SwiftUI

struct DiwaniyaRoomView: View {

    var players: [LobbyPlayer]
    /// Called when I leave (after the exit dialog). Gives the session for 11-D.
    var onExit: (TabooSessionResult) -> Void

    init(players: [LobbyPlayer] = DiwaniyaRoomView.samplePlayers(),
         onExit: @escaping (TabooSessionResult) -> Void = { _ in }) {
        self.players = players
        self.onExit = onExit
    }

    @State private var speakingIDs: Set<UUID> = []
    @State private var mutedIDs: Set<UUID> = []
    @State private var isMicOn = true
    @State private var timesISpoke = 0
    @State private var startDate = Date()

    @State private var topicsOn = false
    @State private var category: DiwaniyaCategory = .work
    @State private var topicIndex = 0
    @State private var showExitDialog = false
    /// A short note for everyone, e.g. "سالفة جديدة من ريم". Shown for 3 seconds.
    @State private var notice: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var me: LobbyPlayer? { players.first(where: \.isMe) }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, GroupTheme.margin)
                    .padding(.top, 8)

                circle
                    .frame(height: topicsOn ? 260 : 380)
                    .padding(.top, topicsOn ? 4 : 24)

                VStack(spacing: GroupTheme.gutter) {
                    if let notice {
                        noticeBanner(notice)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    topicToggleCard
                    if topicsOn {
                        DiwaniyaTopicView(category: $category, topicIndex: $topicIndex, onChange: show)
                    } else {
                        Text("فعّلوه لو تبون موضوع تبدون فيه")
                            .font(GroupTheme.caption)
                            .foregroundStyle(GroupTheme.textSecondary)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, GroupTheme.margin)

                Spacer(minLength: GroupTheme.gutter)

                GroupMicButton(isOn: $isMicOn, size: 72, isLarge: true)
                    .padding(.bottom, 24)
            }
            .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: topicsOn)

            if showExitDialog {
                DiwaniyaExitAlert(
                    onStay: { withAnimation(.easeOut(duration: 0.2)) { showExitDialog = false } },
                    onLeave: leave
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .onAppear(perform: setUp)
        .onChange(of: isMicOn) { _, on in
            guard let me else { return }
            if on {
                mutedIDs.remove(me.id)
            } else {
                mutedIDs.insert(me.id)
                speakingIDs.remove(me.id)
            }
        }
        .task { await pretendTalking() }
    }

    // MARK: Header: exit + title

    private var header: some View {
        HStack(spacing: GroupTheme.gutter) {
            IconButton(systemName: "rectangle.portrait.and.arrow.right") {
                withAnimation(.easeOut(duration: 0.2)) { showExitDialog = true }
            }
            .accessibilityLabel("اطلع من الديوانية")
            Text("ديوانية سلس")
                .font(GroupTheme.subtitle.weight(.semibold))
                .foregroundStyle(GroupTheme.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
        }
    }

    // MARK: Everyone around the fire

    private var circle: some View {
        GeometryReader { geo in
            let size = topicsOn ? 40.0 : 56.0
            let radius = min(geo.size.width, geo.size.height) / 2 - (topicsOn ? 40 : 60)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack {
                Circle()
                    .stroke(GroupTheme.indigo.opacity(0.8), style: StrokeStyle(lineWidth: 1.6, dash: [4, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)

                Campfire()
                    .scaleEffect(topicsOn ? 0.75 : 1)
                    .position(center)

                ForEach(Array(players.prefix(6).enumerated()), id: \.element.id) { i, player in
                    // Seat 0 at the top, then clockwise
                    let angle = (-90.0 + Double(i) * 60.0) * .pi / 180
                    seat(player, size: size)
                        .position(x: center.x + radius * cos(angle),
                                  y: center.y + radius * sin(angle) + 8)
                }
            }
        }
        // Positions are worked out by hand, so keep them from flipping in RTL
        .environment(\.layoutDirection, .leftToRight)
    }

    private func seat(_ player: LobbyPlayer, size: CGFloat) -> some View {
        let talking = speakingIDs.contains(player.id)
        let muted = mutedIDs.contains(player.id)

        return VStack(spacing: 4) {
            PlayerAvatar(avatar: player.avatar, size: size)
                .padding(talking ? 4 : 0)
                .overlay(Circle().strokeBorder(GroupTheme.button, lineWidth: talking ? 4 : 0))
                .overlay(alignment: .bottomLeading) {
                    if muted {
                        Image(systemName: "mic.slash.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(GroupTheme.text)
                            .frame(width: 20, height: 20)
                            .background(GroupTheme.background, in: Circle())
                            .offset(x: -4, y: 2)
                    }
                }
                .scaleEffect(talking && !reduceMotion ? 1.04 : 1)
                .animation(.easeInOut(duration: 0.3), value: talking)

            Text(player.isMe ? "\(player.name) (أنت)" : player.name)
                .font(GroupTheme.caption)
                .foregroundStyle(talking ? GroupTheme.button : GroupTheme.textOnCard)
                .lineLimit(1)
                .fixedSize()
                .environment(\.layoutDirection, .rightToLeft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(seatLabel(player, talking: talking, muted: muted))
    }

    private func seatLabel(_ p: LobbyPlayer, talking: Bool, muted: Bool) -> String {
        var parts = [p.isMe ? "\(p.name)، أنت" : p.name]
        if talking { parts.append("يتكلم الحين") }
        if muted { parts.append("المايك مقفل") }
        return parts.joined(separator: "، ")
    }

    // MARK: "دور سالفة" on / off

    private var topicToggleCard: some View {
        Button {
            topicsOn.toggle()
            // Everyone sees the same thing (Game Center will send it to the others)
            show(topicsOn ? "شغّلت دور سالفة للكل" : "طفّيت دور سالفة للكل")
        } label: {
            HStack(spacing: GroupTheme.gutter) {
                TopicPieIcon()
                    .frame(width: 16, height: 16)
                    .frame(width: 32, height: 32)
                    .background(GroupTheme.modal, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("دور سالفة")
                        .font(GroupTheme.body.weight(.semibold))
                        .foregroundStyle(GroupTheme.text)
                    Text("موضوع يطلع للكل ويسولفون فيه")
                        .font(GroupTheme.caption)
                        .foregroundStyle(GroupTheme.textSecondary)
                }
                Spacer(minLength: 0)
                SwitchShape(isOn: topicsOn)
            }
            .padding(.horizontal, GroupTheme.padding)
            .frame(height: 64)
            .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                    .strokeBorder(GroupTheme.border, lineWidth: GroupTheme.borderWidth)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: topicsOn)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("دور سالفة، موضوع يطلع للكل ويسولفون فيه")
        .accessibilityValue(topicsOn ? "شغال" : "مطفي")
        .accessibilityAddTraits(.isToggle)
    }

    // MARK: Note for everyone

    private func noticeBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 13))
            Text(text)
                .font(GroupTheme.caption.weight(.semibold))
        }
        .foregroundStyle(GroupTheme.buttonText)
        .padding(.horizontal, 16)
        .frame(height: 36)
        .background(GroupTheme.button, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private func show(_ text: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { notice = text }
        Task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation(.easeOut(duration: 0.25)) { if notice == text { notice = nil } }
        }
    }

    // MARK: Pretend room (until Game Center)

    private func setUp() {
        startDate = Date()
        let others = players.filter { !$0.isMe }
        if let first = others.first { speakingIDs = [first.id] }
        // Each person chooses to mute or not
        mutedIDs = isMicOn ? [] : Set(players.filter(\.isMe).map(\.id))
    }

    /// Not in turns: every 2–4 seconds someone with their mic on starts or stops talking,
    /// so sometimes nobody talks and sometimes two people talk at once.
    private func pretendTalking() async {
        var tick = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 2...4)))
            if Task.isCancelled { return }
            tick += 1
            // Now and then someone else changes the topic: everyone sees it and who did it
            if topicsOn, tick % 6 == 0, let other = players.filter({ !$0.isMe }).randomElement() {
                withAnimation(.easeOut(duration: 0.25)) { topicIndex += 1 }
                show("سالفة جديدة من \(other.name)")
                continue
            }
            guard let p = players.filter({ !mutedIDs.contains($0.id) }).randomElement() else { continue }
            withAnimation(.easeOut(duration: 0.25)) {
                if speakingIDs.contains(p.id) {
                    speakingIDs.remove(p.id)
                } else if speakingIDs.count < 2 {
                    speakingIDs.insert(p.id)
                    if p.isMe { timesISpoke += 1 }
                }
            }
        }
    }

    private func leave() {
        let minutes = max(1, Int(Date().timeIntervalSince(startDate) / 60))
        onExit(TabooSessionResult(minutes: minutes, wordsIGuessed: timesISpoke, rounds: 1))
    }

    /// Six sample players; Rim holds this phone.
    static func samplePlayers() -> [LobbyPlayer] {
        let list: [(String, Avatar, Bool)] = [("سلطان", .boyShemagh, false), ("ريم", .girlLongHair, true),
                                              ("عبدالله", .boyGlasses, false), ("نورة", .girlHijab, false),
                                              ("هيا", .girlHeadphones, false), ("ماجد", .boyHoodie, false)]
        return list.map { LobbyPlayer(name: $0.0, isMe: $0.2, isReady: true, avatar: $0.1) }
    }
}

// MARK: - Small pieces

/// The four-colour circle next to "دور سالفة".
private struct TopicPieIcon: View {
    var body: some View {
        ZStack {
            quarter(from: -90, color: GroupTheme.highlight)
            quarter(from: 0, color: GroupTheme.wordCard)
            quarter(from: 90, color: GroupTheme.textHint)
            quarter(from: 180, color: GroupTheme.button)
        }
        .accessibilityHidden(true)
    }

    private func quarter(from start: Double, color: Color) -> some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            Path { p in
                p.move(to: c)
                p.addArc(center: c, radius: r, startAngle: .degrees(start),
                         endAngle: .degrees(start + 90), clockwise: false)
                p.closeSubpath()
            }
            .fill(color)
        }
    }
}

/// On / off switch drawn to match the design (on: indigo).
private struct SwitchShape: View {
    let isOn: Bool
    var body: some View {
        Capsule()
            .fill(isOn ? GroupTheme.indigo : GroupTheme.background)
            .overlay(Capsule().strokeBorder(isOn ? .clear : GroupTheme.border, lineWidth: 1))
            .frame(width: 52, height: 32)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle().fill(GroupTheme.text)
                    .frame(width: 24, height: 24)
                    .padding(4)
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isOn)
    }
}

#Preview("11-A الديوانية") {
    DiwaniyaRoomView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
