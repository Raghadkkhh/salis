//
//  TabooResultView.swift
//  salis
//
//  10-E: the end of "قول بس لا تقول". The players around a campfire,
//  how long we played, how many words I guessed, and two quick ratings.
//

import SwiftUI

/// What one game session gives the result screen.
struct TabooSessionResult: Equatable {
    var minutes: Int
    var wordsIGuessed: Int
    var rounds: Int
}

struct TabooResultView: View {

    var players: [LobbyPlayer]
    var result: TabooSessionResult

    var onClose: () -> Void
    /// Gets the two ratings (1 to 5). Later: saved locally so they show in رحلتي.
    var onSave: (_ benefit: Int, _ confidence: Int) -> Void
    var onPlayAgain: () -> Void
    /// What changes for the Diwaniya (11-D). Defaults = Taboo (10-E).
    var gameTitle = "قول بس لا تقول"
    var showsRounds = true
    var countTitle = "كم كلمة خمّنت"
    var secondaryTitle = "العب مرة ثانية"

    init(players: [LobbyPlayer] = TabooGameView.samplePlayers(me: 0),
         result: TabooSessionResult = TabooSessionResult(minutes: 18, wordsIGuessed: 4, rounds: 5),
         onClose: @escaping () -> Void = {},
         onSave: @escaping (_ benefit: Int, _ confidence: Int) -> Void = { _, _ in },
         onPlayAgain: @escaping () -> Void = {},
         gameTitle: String = "قول بس لا تقول",
         showsRounds: Bool = true,
         countTitle: String = "كم كلمة خمّنت",
         secondaryTitle: String = "العب مرة ثانية") {
        self.gameTitle = gameTitle
        self.showsRounds = showsRounds
        self.countTitle = countTitle
        self.secondaryTitle = secondaryTitle
        self.players = players
        self.result = result
        self.onClose = onClose
        self.onSave = onSave
        self.onPlayAgain = onPlayAgain
    }

    @State private var benefit: Int?
    @State private var confidence: Int?

    private var canSave: Bool { benefit != nil && confidence != nil }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, GroupTheme.margin)
                    .padding(.top, 8)

                CampfireScene(players: players)
                    .frame(height: 180)

                ScrollView {
                    VStack(spacing: GroupTheme.gutter) {
                        statsCard
                        RatingCard(question: "كم نسبة استفادتك من الجلسة؟",
                                   low: "قليلة", high: "كبيرة", selection: $benefit)
                        RatingCard(question: "ما مدى ثقتك بنفسك خلال الجلسة؟",
                                   low: "غير واثق", high: "واثق", selection: $confidence)
                        journeyNote
                            .padding(.top, 4)
                        buttons
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, GroupTheme.margin)
                    .padding(.top, GroupTheme.padding)
                    .padding(.bottom, GroupTheme.padding)
                }
                .scrollIndicators(.hidden)
                .background(GroupTheme.panelDeep.ignoresSafeArea(edges: .bottom))
            }
        }
    }

    /// Arabic counting: جولة، جولتين، ٣ جولات، ١١ جولة
    private var roundsText: String {
        let n = result.rounds
        switch n {
        case 1: return "جولة"
        case 2: return "جولتين"
        case 3...10: return "\(RoomCode.arabicDigits(String(n))) جولات"
        default: return "\(RoomCode.arabicDigits(String(n))) جولة"
        }
    }

    // MARK: Header: game + rounds, close

    private var header: some View {
        HStack {
            // ✕ first = on the right (RTL), same place as the exit button in the game
            IconButton(systemName: "xmark", iconSize: GroupTheme.closeIconSize, action: onClose)
                .accessibilityLabel("سكّر")
            Spacer()
            // A small dot between the two, not "·", which looks like the Arabic zero (٠)
            HStack(spacing: 8) {
                Text(gameTitle)
                if showsRounds {
                    Circle()
                        .fill(GroupTheme.textHint)
                        .frame(width: 4, height: 4)
                    Text(roundsText)
                }
            }
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.text)
                .accessibilityElement(children: .combine)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(GroupTheme.modal, in: .rect(cornerRadius: GroupTheme.radiusCard))
        }
    }

    // MARK: Session time + words I guessed

    private var statsCard: some View {
        HStack(spacing: 0) {
            stat(title: "وقت الجلسة", value: "\(RoomCode.arabicDigits(String(result.minutes))) د")
            Rectangle()
                .fill(GroupTheme.border)
                .frame(width: 1, height: 44)
            stat(title: countTitle, value: RoomCode.arabicDigits(String(result.wordsIGuessed)))
        }
        .frame(height: 80)
        .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .strokeBorder(GroupTheme.border, lineWidth: GroupTheme.borderWidth)
        )
    }

    private func stat(title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textSecondary)
            Text(value)
                .font(GroupTheme.title.weight(.semibold))
                .foregroundStyle(GroupTheme.text)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: Note + buttons

    private var journeyNote: some View {
        HStack(spacing: 8) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 14))
                .foregroundStyle(GroupTheme.textHint)
            Text("تظهر لك نتائج التقييم في رحلتي")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: GroupTheme.gutter) {
            Button {
                if let benefit, let confidence { onSave(benefit, confidence) }
            } label: {
                Text("احفظ وكمّل")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText.opacity(canSave ? 1 : 0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .background(GroupTheme.button.opacity(canSave ? 1 : 0.35),
                                in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
            .disabled(!canSave)
            .animation(.easeOut(duration: 0.2), value: canSave)

            Button(action: onPlayAgain) {
                Text(secondaryTitle)
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: GroupTheme.radiusButton)
                            .strokeBorder(GroupTheme.indigoLight, lineWidth: GroupTheme.borderWidth)
                    )
            }
        }
    }
}

// MARK: - Rating 1 to 5

private struct RatingCard: View {
    let question: String
    let low: String
    let high: String
    @Binding var selection: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(question)
                .font(GroupTheme.secondary.weight(.semibold))
                .foregroundStyle(GroupTheme.text)

            HStack {
                ForEach(1...5, id: \.self) { value in
                    let isOn = selection == value
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = value }
                    } label: {
                        Text(RoomCode.arabicDigits(String(value)))
                            .font(GroupTheme.secondary)
                            .foregroundStyle(isOn ? GroupTheme.background : GroupTheme.textOnCard)
                            .frame(width: 40, height: 40)
                            .background(isOn ? GroupTheme.peach : GroupTheme.modal, in: Circle())
                            .padding(2)
                            .overlay(Circle().strokeBorder(isOn ? GroupTheme.button : .clear, lineWidth: 2))
                            .scaleEffect(isOn ? 1.05 : 1)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: selection) { _, new in new == value }
                    .accessibilityLabel("\(value) من ٥")
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    if value < 5 { Spacer(minLength: 0) }
                }
            }

            HStack {
                Text(low)
                Spacer()
                Text(high)
            }
            .font(GroupTheme.caption)
            .foregroundStyle(GroupTheme.textHint)
            .accessibilityHidden(true)
        }
        .padding(GroupTheme.padding)
        .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: GroupTheme.radiusCard)
                .strokeBorder(GroupTheme.border, lineWidth: GroupTheme.borderWidth)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(question)
    }
}

// MARK: - Players around a campfire

private struct CampfireScene: View {
    let players: [LobbyPlayer]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                // the ground
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h - 30))
                    p.addLine(to: CGPoint(x: w, y: h - 52))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(GroupTheme.glowTop.opacity(0.85))

                Campfire()
                    .position(x: w / 2, y: h - 66)

                // players on an arc around the fire
                ForEach(Array(players.prefix(6).enumerated()), id: \.element.id) { i, player in
                    let point = seat(i, of: min(players.count, 6), w: w, h: h)
                    PlayerAvatar(avatar: player.avatar, size: 44)
                        .position(point)
                        .accessibilityLabel(player.name)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("اللاعبين حول النار")
    }

    /// Seats from the top of the arc outwards, alternating sides.
    private func seat(_ i: Int, of n: Int, w: CGFloat, h: CGFloat) -> CGPoint {
        let angles: [Double] = n <= 1 ? [90] : (0..<n).map { 160 - Double($0) * (140 / Double(n - 1)) }
        // order: middle first, then right, left, right, left...
        let order = (0..<n).sorted { abs(angles[$0] - 90) < abs(angles[$1] - 90) }
        let a = angles[order[i]] * .pi / 180
        let cx = w / 2, cy = h - 40
        return CGPoint(x: cx + 135 * cos(a), y: cy - 120 * sin(a))
    }
}

struct Campfire: View {
    @State private var flicker = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule().fill(GroupTheme.indigoLight).frame(width: 60, height: 8).rotationEffect(.degrees(12))
            Capsule().fill(GroupTheme.indigo).frame(width: 60, height: 8).rotationEffect(.degrees(-12))
            ZStack(alignment: .bottom) {
                FlameShape().fill(GroupTheme.highlight).frame(width: 32, height: 50)
                FlameShape().fill(GroupTheme.wordCard).frame(width: 15, height: 24).offset(y: -4)
            }
            .scaleEffect(x: 1, y: flicker ? 1.06 : 0.96, anchor: .bottom)
            .offset(y: -6)
        }
        .frame(width: 70, height: 64)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { flicker = true }
        }
        .accessibilityHidden(true)
    }
}

struct FlameShape: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, x = r.minX, y = r.minY
        let cy = y + h - w / 2
        var p = Path()
        p.move(to: CGPoint(x: x + w / 2, y: y))
        p.addCurve(to: CGPoint(x: x + w, y: cy),
                   control1: CGPoint(x: x + w * 0.62, y: y + h * 0.22),
                   control2: CGPoint(x: x + w, y: y + h * 0.42))
        p.addArc(center: CGPoint(x: x + w / 2, y: cy), radius: w / 2,
                 startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.addCurve(to: CGPoint(x: x + w / 2, y: y),
                   control1: CGPoint(x: x, y: y + h * 0.42),
                   control2: CGPoint(x: x + w * 0.38, y: y + h * 0.22))
        return p
    }
}

#Preview {
    TabooResultView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
