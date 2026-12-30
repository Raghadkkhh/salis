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
    /// Previews only: the name of another player who turns on "دور سالفة" and then
    /// changes the topic, so we can see what this phone shows when someone else does it.
    var demoTopicBy: String?

    /// Real people on other phones (Game Center). Off: sample players who talk at random.
    var online = false
    @State private var session = GameCenterSession.shared

    init(players: [LobbyPlayer] = DiwaniyaRoomView.samplePlayers(),
         online: Bool = false,
         demoTopicBy: String? = nil,
         onExit: @escaping (TabooSessionResult) -> Void = { _ in }) {
        self.players = players
        self.online = online
        self.demoTopicBy = demoTopicBy
        self.onExit = onExit
    }

    @State private var speakingIDs: Set<UUID> = []
    @State private var mutedIDs: Set<UUID> = []
    @State private var isMicOn = false   // starts off; the player turns it on
    @State private var timesISpoke = 0
    @State private var startDate = Date()

    @State private var topicsOn = false
    @State private var category: DiwaniyaCategory = .work
    @State private var topicIndex = 0
    /// Who turned on "دور سالفة" for everyone. Anyone can pick topics, and anyone can
    /// turn it off on their own phone only (it stays on for the rest).
    @State private var topicOwner: LobbyPlayer?
    /// Who picked the topic on screen now (anyone can press "غيّر السالفة").
    @State private var topicChooser: LobbyPlayer?
    @State private var showExitDialog = false
    /// Everyone seen in the room, to name whoever leaves.
    @State private var seen: [UUID: LobbyPlayer] = [:]
    /// A short note for everyone, e.g. "سالفة جديدة من ريم". Shown for 3 seconds.
    @State private var notice: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var me: LobbyPlayer? { players.first(where: \.isMe) }

    /// "دور سالفة" is on and someone else started it (used by the pretend room).
    private var isLocked: Bool { topicsOn && !(topicOwner?.isMe ?? true) }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, GroupTheme.margin)
                    .padding(.top, 8)

                // The layout never moves: the circle keeps its size and the topic
                // area keeps its space, whether "دور سالفة" is on or off.
                circle
                    .frame(height: 240)
                    .padding(.bottom, 4)

                VStack(spacing: GroupTheme.gutter) {
                    noticeSlot
                    topicToggleCard
                    topicArea
                }
                .padding(.horizontal, GroupTheme.margin)

                Spacer(minLength: 0)

                GroupMicButton(isOn: $isMicOn, size: 72, isLarge: true)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: topicsOn)

            if showExitDialog {
                DiwaniyaExitAlert(
                    onStay: { withAnimation(.easeOut(duration: 0.2)) { showExitDialog = false } },
                    onLeave: leave
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        // Weak connection: a note at the top until it's back
        .overlay(alignment: .top) {
            if online {
                WeakConnectionBanner()
                    .padding(.top, 64)
                    .animation(.easeInOut(duration: 0.3), value: session.connectionWeak)
                    .animation(.easeInOut(duration: 0.3), value: session.weakIDs)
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
        .task { if online { await watchTalking() } else { await pretendTalking() } }
        .task { if !online { await otherPlayerUsesTopics() } }
        .onAppear { if online { session.onGameMessage = { receive($0) } } }
        .onDisappear { if online { session.onGameMessage = nil } }
        .onChange(of: session.mutedIDs) { _, muted in if online { mutedIDs = muted } }
        // Someone came in or left: the circle grows or shrinks, and a short note says who
        .onChange(of: players.map(\.id)) { old, new in
            guard online else { return }
            for p in players { seen[p.id] = p }
            let before = Set(old), now = Set(new)
            guard !now.isEmpty else { return }          // the list is being refreshed
            if let came = players.first(where: { !before.contains($0.id) && !$0.isMe }) {
                show("\(came.name) \(came.say("دخلت", "دخل")) الديوانية")
            } else if let goneID = old.first(where: { !now.contains($0) && $0 != me?.id }),
                      let gone = seen[goneID] {
                show("\(gone.name) \(gone.say("طلعت", "طلع")) من الديوانية")
            }
        }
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
            let size: CGFloat = 44
            let full: CGFloat = min(geo.size.width, geo.size.height) / 2 - 44
            // The circle grows as people join (full size at 6)
            let seated = min(max(players.count, 1), 6)
            let radius: CGFloat = full * (0.6 + 0.4 * CGFloat(seated) / 6)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack {
                Circle()
                    .stroke(GroupTheme.indigo.opacity(0.8), style: StrokeStyle(lineWidth: 1.6, dash: [4, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)

                Campfire()
                    .scaleEffect(0.8)
                    .position(center)

                ForEach(Array(players.prefix(6).enumerated()), id: \.element.id) { i, player in
                    // Seat 0 at the top, then clockwise
                    seat(player, size: size)
                        .position(seatPoint(i, of: seated, center: center, radius: radius))
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
        }
        // Positions are worked out by hand, so keep them from flipping in RTL
        .environment(\.layoutDirection, .leftToRight)
        // People come and go: seats slide to their new places and the circle grows or shrinks
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.8), value: players.count)
    }

    /// Seats spread evenly around the fire: 2 people face each other, 3 make a triangle…
    private func seatPoint(_ i: Int, of count: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let angle: Double = (-90.0 + Double(i) * 360.0 / Double(max(count, 1))) * .pi / 180
        let x: CGFloat = center.x + radius * CGFloat(cos(angle))
        let y: CGFloat = center.y + radius * CGFloat(sin(angle))
        return CGPoint(x: x, y: y)
    }

    private func seat(_ player: LobbyPlayer, size: CGFloat) -> some View {
        let talking = speakingIDs.contains(player.id)
        let muted = mutedIDs.contains(player.id)
        let label = seatLabel(player, talking: talking, muted: muted)
        return DiwaniyaSeat(player: player, size: size, talking: talking, muted: muted,
                            reduceMotion: reduceMotion)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
    }

    private func seatLabel(_ p: LobbyPlayer, talking: Bool, muted: Bool) -> String {
        var parts = [p.isMe ? "\(p.name)، أنت" : p.name]
        if talking { parts.append("يتكلم الحين") }
        if muted { parts.append("المايك مقفل") }
        return parts.joined(separator: "، ")
    }

    // MARK: "دور سالفة" on / off

    private var topicToggleCard: some View {
        Button(action: toggleTopics) {
            DiwaniyaTopicToggleRow(isOn: topicsOn, subtitle: topicSubtitle)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: topicsOn)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("دور سالفة، \(topicSubtitle)")
        .accessibilityValue(topicsOn ? "شغال" : "مطفي")
        .accessibilityAddTraits(.isToggle)
    }

    /// Turning it on starts it for everyone (if nobody has). Turning it off hides it
    /// on my phone only: it stays on for everyone else.
    private func toggleTopics() {
        if topicsOn {
            topicsOn = false
            show("طفّيته عندك بس، باقي شغال عند الكل")
        } else if topicOwner == nil {
            topicsOn = true
            topicOwner = me
            topicChooser = me
            show("شغّلت دور سالفة للكل")
            if online, let me {
                session.send(.topicsOn(by: me.id))
                session.send(.topic(category: category.rawValue, index: topicIndex, by: me.id))
            }
        } else {
            topicsOn = true
            show("رجّعت دور سالفة عندك")
        }
    }

    /// "اختارتها ريم" on the topic card, only on other people's phones.
    private var chosenByText: String? {
        guard let chooser = topicChooser, !chooser.isMe else { return nil }
        let verb = chooser.say("اختارتها", "اختارها")
        return "\(verb) \(chooser.name)"
    }

    private var topicSubtitle: String {
        guard let owner = topicOwner, !owner.isMe else { return "موضوع يطلع للكل ويسولفون فيه" }
        let rest = owner.say("شغّلته للكل، وتقدر تطفيه عندك", "شغّله للكل، وتقدر تطفيه عندك")
        return "\(owner.name) \(rest)"
    }

    // MARK: Fixed slots (so nothing jumps)

    /// Always 36 high: the yellow note shows here for 3 seconds.
    private var noticeSlot: some View {
        ZStack {
            if let notice {
                noticeBanner(notice)
                    .transition(.opacity)
            } else if isWaiting {
                waitingBanner
                    .transition(.opacity)
            }
        }
        .frame(height: 36)
    }

    /// Online and alone: wait for someone to come in.
    private var isWaiting: Bool { online && players.count < 2 }

    private var waitingBanner: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
                .tint(GroupTheme.textSecondary)
            Text("ننتظر أحد يدخل… ممكن ياخذ ثواني")
                .font(GroupTheme.caption.weight(.semibold))
                .foregroundStyle(GroupTheme.textSecondary)
        }
        .padding(.horizontal, 16)
        .frame(height: 36)
        .background(GroupTheme.card2, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    /// Always the same height: the topic when on, a short hint when off.
    private var topicArea: some View {
        ZStack(alignment: .top) {
            if topicsOn {
                DiwaniyaTopicView(category: $category, topicIndex: $topicIndex,
                                  chosenBy: chosenByText) { text in
                    topicChooser = me   // I picked it
                    show(text)
                    if online, let me {
                        session.send(.topic(category: category.rawValue, index: topicIndex, by: me.id))
                    }
                }
                    .transition(.opacity)
            } else {
                Text("فعّلوه لو تبون موضوع تبدون فيه")
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.textSecondary)
                    .padding(.top, 8)
                    .transition(.opacity)
            }
        }
        .frame(height: 244, alignment: .top)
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

    // MARK: Real room (Game Center)

    /// What the others did: turned on "دور سالفة" or picked a topic.
    private func receive(_ message: GroupMessage) {
        switch message {
        case .topicsOn(let by):
            guard let owner = session.players.first(where: { $0.id == by }) else {
                print("🎮 GameCenter: topicsOn from unknown id \(by), room has \(session.players.map(\.id))")
                return
            }
            withAnimation { topicsOn = true; topicOwner = owner; topicChooser = owner }
            show("\(owner.name) \(owner.say("شغّلت دور سالفة", "شغّل دور سالفة"))")
        case .topic(let raw, let index, let by):
            guard let chooser = session.players.first(where: { $0.id == by }),
                  let newCategory = DiwaniyaCategory(rawValue: raw) else {
                print("🎮 GameCenter: topic from unknown id \(by), room has \(session.players.map(\.id))")
                return
            }
            withAnimation(.easeOut(duration: 0.25)) {
                category = newCategory
                topicIndex = index
                topicChooser = chooser
                if topicOwner == nil { topicOwner = chooser; topicsOn = true }
            }
            show("\(chooser.name) \(chooser.say("اختارت سالفة جديدة", "اختار سالفة جديدة"))")
        default:
            break
        }
    }

    /// The yellow ring follows real voices: whoever is loud enough now.
    private func watchTalking() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(250))
            let now = session.speakingIDs().subtracting(mutedIDs)
            if let me, now.contains(me.id), !speakingIDs.contains(me.id) { timesISpoke += 1 }
            if now != speakingIDs {
                withAnimation(.easeOut(duration: 0.2)) { speakingIDs = now }
            }
        }
    }

    // MARK: Pretend room (until Game Center)

    private func setUp() {
        startDate = Date()
        if online { mutedIDs = session.mutedIDs; return }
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
            // Now and then whoever holds "دور سالفة" (not me) picks a new topic
            if isLocked, tick % 6 == 0, let owner = topicOwner {
                withAnimation(.easeOut(duration: 0.25)) { topicIndex += 1; topicChooser = owner }
                let picked = owner.say("اختارت سالفة جديدة", "اختار سالفة جديدة")
                show("\(owner.name) \(picked)")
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

    /// What my phone shows when someone else turns on "دور سالفة" or changes the topic.
    /// Game Center will send this later; for now a Preview plays it.
    private func otherPlayerUsesTopics() async {
        guard let owner = players.first(where: { $0.name == demoTopicBy && !$0.isMe }) else { return }
        try? await Task.sleep(for: .seconds(1.5))
        withAnimation { topicsOn = true; topicOwner = owner; topicChooser = owner }
        let turnedOn = owner.say("شغّلت دور سالفة", "شغّل دور سالفة")
        show("\(owner.name) \(turnedOn)")
        try? await Task.sleep(for: .seconds(5))
        withAnimation(.easeOut(duration: 0.25)) { category = .travel; topicIndex = 0; topicChooser = owner }
        let picked = owner.say("اختارت سالفة جديدة", "اختار سالفة جديدة")
        show("\(owner.name) \(picked)")
    }

    private func leave() {
        let minutes = max(1, Int(Date().timeIntervalSince(startDate) / 60))
        onExit(TabooSessionResult(minutes: minutes, wordsIGuessed: timesISpoke, rounds: 1))
    }

    /// Six sample players; `me` holds this phone (Rim by default).
    static func samplePlayers(me: String = "ريم") -> [LobbyPlayer] {
        let list: [(String, Avatar)] = [("سلطان", .boyShemagh), ("ريم", .girlLongHair),
                                        ("عبدالله", .boyGlasses), ("نورة", .girlHijab),
                                        ("هيا", .girlHeadphones), ("ماجد", .boyHoodie)]
        return list.map { LobbyPlayer(name: $0.0, isMe: $0.0 == me, isReady: true, avatar: $0.1) }
    }
}

// MARK: - Small pieces

/// The "دور سالفة" card: pie icon, title, subtitle and the switch.
private struct DiwaniyaTopicToggleRow: View {
    let isOn: Bool
    let subtitle: String

    var body: some View {
        HStack(spacing: GroupTheme.gutter) {
            icon
            titles
            Spacer(minLength: 0)
            SwitchShape(isOn: isOn)
        }
        .padding(.horizontal, GroupTheme.padding)
        .frame(height: 64)
        .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(border)
    }

    private var icon: some View {
        TopicPieIcon()
            .frame(width: 16, height: 16)
            .frame(width: 32, height: 32)
            .background(GroupTheme.modal, in: Circle())
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("دور سالفة")
                .font(GroupTheme.body.weight(.semibold))
                .foregroundStyle(GroupTheme.text)
            Text(subtitle)
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textSecondary)
        }
    }

    private var border: some View {
        RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
            .strokeBorder(GroupTheme.border, lineWidth: GroupTheme.borderWidth)
    }
}

/// One person around the fire: avatar, yellow ring while talking, mic badge when muted, name.
/// Kept in its own view so the compiler (and Previews) handle it quickly.
private struct DiwaniyaSeat: View {
    let player: LobbyPlayer
    let size: CGFloat
    let talking: Bool
    let muted: Bool
    let reduceMotion: Bool

    private var ringWidth: CGFloat { talking ? 4 : 0 }
    private var name: String { player.isMe ? "\(player.name) (أنت)" : player.name }
    private var nameColor: Color { talking ? GroupTheme.button : GroupTheme.textOnCard }
    private var grow: CGFloat { talking && !reduceMotion ? 1.04 : 1 }

    var body: some View {
        VStack(spacing: 4) {
            avatar
            Text(name)
                .font(GroupTheme.caption)
                .foregroundStyle(nameColor)
                .lineLimit(1)
                .fixedSize()
                .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var avatar: some View {
        PlayerAvatar(avatar: player.avatar, size: size)
            .padding(talking ? 4 : 0)
            .overlay(Circle().strokeBorder(GroupTheme.button, lineWidth: ringWidth))
            .overlay(alignment: .bottomLeading) { muteBadge }
            .scaleEffect(grow)
            .animation(.easeInOut(duration: 0.3), value: talking)
    }

    @ViewBuilder private var muteBadge: some View {
        if muted {
            MicOffBadge()
                .offset(x: -4, y: 2)
        }
    }
}

private extension LobbyPlayer {
    /// Picks the girl's or the boy's wording from the avatar (we have no other gender info).
    func say(_ girl: String, _ boy: String) -> String {
        switch avatar {
        case .girlHijab, .girlLongHair, .girlHeadphones: return girl
        default: return boy
        }
    }
}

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
/// Arabic (RTL) like the iOS switch: on = knob on the left, off = knob on the right.
private struct SwitchShape: View {
    let isOn: Bool
    var body: some View {
        ZStack {
            Capsule()
                .fill(isOn ? GroupTheme.indigo : GroupTheme.background)
                .overlay(Capsule().strokeBorder(isOn ? .clear : GroupTheme.border, lineWidth: 1))
            // Knob placed by order in a left-to-right row, so it is always where we want it
            HStack(spacing: 0) {
                if isOn {
                    knob
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                    knob
                }
            }
            .padding(4)
        }
        .frame(width: 52, height: 32)
        .environment(\.layoutDirection, .leftToRight)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isOn)
    }

    private var knob: some View {
        Circle().fill(GroupTheme.text)
            .frame(width: 24, height: 24)
    }
}

/// Rim's phone: she turns on "دور سالفة" by herself (tap the switch).
#Preview("11-A جوال ريم") {
    DiwaniyaRoomView(players: DiwaniyaRoomView.samplePlayers(me: "ريم"))
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

/// Abdullah's phone: Rim turns on "دور سالفة", then picks a new topic. He can't change it.
#Preview("11-A جوال عبدالله") {
    DiwaniyaRoomView(players: DiwaniyaRoomView.samplePlayers(me: "عبدالله"), demoTopicBy: "ريم")
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

/// Noura's phone: the same, seen by someone else.
#Preview("11-A جوال نورة") {
    DiwaniyaRoomView(players: DiwaniyaRoomView.samplePlayers(me: "نورة"), demoTopicBy: "ريم")
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
