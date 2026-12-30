//
//  GroupComponents.swift
//  salis
//
//  Small views used by more than one group screen (قول بس لا تقول and the Diwaniya):
//  background, back button, cards drawing, timer ring, badges, chips and the campfire.
//

import SwiftUI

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

struct IconButton: View {
    let systemName: String
    var iconSize: CGFloat = GroupTheme.iconSize
    let action: () -> Void

    /// ♿ What VoiceOver says (the icon alone has no Arabic name)
    private var label: String {
        switch systemName {
        case "chevron.backward", "chevron.right", "chevron.left": return "رجوع"
        case "xmark": return "إغلاق"
        case "rectangle.portrait.and.arrow.right": return "بطلع"
        default: return "زر"
        }
    }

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
        .accessibilityLabel(Text(label))
    }
}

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

/// Shows when the connection is weak (mine, or someone else's) and goes away when it's back.
struct WeakConnectionBanner: View {
    var session = GameCenterSession.shared

    private var text: String? {
        if session.connectionWeak { return "الاتصال ضعيف… نحاول نرجّعك" }
        let names = session.players.filter { session.weakIDs.contains($0.id) }.map(\.name)
        guard let first = names.first else { return nil }
        return names.count == 1 ? "اتصال \(first) ضعيف" : "اتصال بعض اللاعبين ضعيف"
    }

    var body: some View {
        if let text {
            HStack(spacing: 8) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 13, weight: .semibold))
                    .accessibilityHidden(true)
                Text(text)
                    .font(GroupTheme.caption.weight(.semibold))
            }
            .foregroundStyle(GroupTheme.background)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .background(GroupTheme.highlight, in: Capsule())
            .transition(.move(edge: .top).combined(with: .opacity))
            .accessibilityElement(children: .combine)
        }
    }
}

/// Small mic-slash circle on the picture of someone whose mic is off.
struct MicOffBadge: View {
    var body: some View {
        Image(systemName: "mic.slash.fill")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(GroupTheme.text)
            .frame(width: 20, height: 20)
            .background(GroupTheme.background, in: Circle())
            .accessibilityHidden(true)
    }
}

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
