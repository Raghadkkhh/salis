//
//  OnboardingViews.swift
//  salis
//
//  The splash and the four onboarding screens:
//  Splash → 0-A أهلا → 0-B الدعاء → 0-C قبل ما نبدأ → 0-D حدد أهدافك
//  Text uses Apple's Dynamic Type styles; content stays in the safe area.
//

import SwiftUI

// MARK: - ==================== Splash ====================

/// Splash: shows the finished سلس logo for a moment, then fades into أهلا,
/// where the full animation plays. Tap anywhere to skip.
struct SplashView: View {
    /// Seconds into the animation to show (SplashTimeline.end = the finished logo).
    let startAt: Double
    let onSkip: () -> Void

    @State private var logoOpacity: Double = 0

    var body: some View {
        ZStack {
            WelcomeBackground()

            SalisLogoAnimation(startAt: startAt)
                .frame(height: 260)
                .opacity(logoOpacity)
        }
        .contentShape(Rectangle())
        .onTapGesture { onSkip() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.Splash.accessibility))
        .accessibilityHint(Text(L10n.Prayer.accessibilityHint))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onSkip() }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                logoOpacity = 1
            }
        }
    }
}

// MARK: - ==================== Animated سلس logo ====================

/// The voice line draws in, turns into a speaking wave, then settles into
/// the word سلس written as one line, and its marks fade in.
/// Plays once (about 7 s). With Reduce Motion on, it shows the finished logo.
struct SalisLogoAnimation: View {
    /// Seconds into the animation to start from (0 = from the beginning).
    var startAt: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate = Date()
    @State private var isFinished = false

    var body: some View {
        let purple = Color.indigo400
        let yellow = Color.yellow500
        let done = reduceMotion || isFinished || startAt >= SplashTimeline.end

        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: done)) { timeline in
            let time = done ? SplashTimeline.end : startAt + timeline.date.timeIntervalSince(startDate)

            Canvas { context, size in
                SplashArt.draw(in: &context, size: size, time: time, purple: purple, yellow: yellow)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(Text(L10n.Welcome.waveLabel))
        .onAppear {
            startDate = Date()
        }
        .task {
            // Stop redrawing once the logo is complete.
            guard !reduceMotion, startAt < SplashTimeline.end else { return }
            try? await Task.sleep(for: .seconds(SplashTimeline.end - startAt))
            isFinished = true
        }
    }
}

/// Timing of the animation, in seconds.
enum SplashTimeline {
    /// The logo is complete and has been shown for a moment.
    static let end: Double = 6.9
}

/// Draws the animation at a given moment.
/// All shapes are traced from the animation video (drawn on a 382 pt wide canvas).
enum SplashArt {
    /// The word سلس as one line: (x, height; minus = up), on a 382 pt wide canvas.
    nonisolated static let logoKeys: [(Double, Double)] = [
        (0, 0), (118, 0), (124, 3), (135, 30), (143, 6), (150, -14), (158, 1), (167, 3),
        (176, -6), (183, -14), (190, -2), (197, 3), (203, -6), (209, -15), (216, -2), (226, 5),
        (233, 0), (238, -20), (243, -58), (247, -64), (251, -58), (255, -20), (259, -2), (263, 1),
        (272, -3), (280, -7), (285, 0), (287, 2), (293, -3), (300, -7), (306, 0), (312, 0), (382, 0)
    ]

    /// The logo line sampled every 1 pt across the canvas.
    nonisolated static let logoSamples: [Double] = (0...382).map { smoothLogo(at: Double($0)) }

    nonisolated static func draw(in context: inout GraphicsContext, size: CGSize, time t: Double,
                                 purple: Color, yellow: Color) {
        let scale = Double(size.width) / 382
        let midY = Double(size.height) / 2
        let width = Double(size.width)

        // 1) Purple line draws from right to left, 2) yellow sweeps over it.
        if t < 2.0 {
            let purpleProgress = ease(progress(t, 0.0, 1.2))
            let yellowProgress = ease(progress(t, 1.2, 2.0))
            if purpleProgress > 0 {
                context.stroke(line(from: width * (1 - purpleProgress), to: width, y: midY),
                               with: .color(purple), lineWidth: 2 * scale)
            }
            if yellowProgress > 0 {
                context.stroke(line(from: width * (1 - yellowProgress), to: width, y: midY),
                               with: .color(yellow), lineWidth: 2.5 * scale)
            }
            return
        }

        // 3) Speaking wave, 4) settling into the word.
        let settle = ease(progress(t, 4.9, 5.6))
        let waveAmount = ease(progress(t, 2.0, 3.4)) * (1 - ease(progress(t, 5.0, 5.6)))
        let logoAmount = 0.35 * ease(progress(t, 2.6, 3.6)) * (1 - settle) + settle

        if waveAmount > 0.01 {
            var echo = Path()
            for x in stride(from: 0, through: 382, by: 2) {
                let dy = waveAmount * 0.75 * wave(at: Double(x), time: t - 0.12)
                let point = CGPoint(x: Double(x) * scale, y: midY + dy * scale)
                if x == 0 { echo.move(to: point) } else { echo.addLine(to: point) }
            }
            context.stroke(echo, with: .color(purple.opacity(0.8 * waveAmount)),
                           style: StrokeStyle(lineWidth: 1.6 * scale, lineCap: .round, lineJoin: .round))
        }

        var main = Path()
        for x in stride(from: 0, through: 382, by: 2) {
            let dy = logoAmount * logoSamples[x] + waveAmount * wave(at: Double(x), time: t)
            let point = CGPoint(x: Double(x) * scale, y: midY + dy * scale)
            if x == 0 { main.move(to: point) } else { main.addLine(to: point) }
        }
        context.stroke(main, with: .color(yellow),
                       style: StrokeStyle(lineWidth: (2.5 + 2 * settle) * scale, lineCap: .round, lineJoin: .round))

        // 5) The marks fade in: small circle, fatha above, kasra below.
        let marks = ease(progress(t, 5.6, 6.3))
        guard marks > 0 else { return }
        let lift = (1 - marks) * 4
        func point(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: x * scale, y: midY + (y - 209 + lift) * scale)
        }
        let markColor = yellow.opacity(marks)
        let markStyle = StrokeStyle(lineWidth: 4.5 * scale, lineCap: .round)

        let radius = 5 * scale
        let centre = point(160.5, 124.5)
        context.stroke(Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                              width: radius * 2, height: radius * 2)),
                       with: .color(markColor), lineWidth: 3 * scale)

        var fatha = Path()
        fatha.move(to: point(281, 128))
        fatha.addLine(to: point(316, 117))
        context.stroke(fatha, with: .color(markColor), style: markStyle)

        var kasra = Path()
        kasra.move(to: point(216, 272))
        kasra.addLine(to: point(251, 259))
        context.stroke(kasra, with: .color(markColor), style: markStyle)
    }

    // MARK: Helpers

    /// The moving voice wave, strongest in the middle of the word.
    nonisolated static func wave(at x: Double, time t: Double) -> Double {
        let envelope = exp(-pow((x - 215) / 55, 2))
        let speaking = 0.75 + 0.25 * sin(t * 3.1) * sin(t * 1.7 + 1)
        return sin(2 * Double.pi * x / 19 - t * 9) * 34 * envelope * speaking
    }

    nonisolated static func line(from startX: Double, to endX: Double, y: Double) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: startX, y: y))
        path.addLine(to: CGPoint(x: endX, y: y))
        return path
    }

    nonisolated static func progress(_ t: Double, _ start: Double, _ end: Double) -> Double {
        min(max((t - start) / (end - start), 0), 1)
    }

    nonisolated static func ease(_ value: Double) -> Double {
        value * value * (3 - 2 * value)
    }

    /// Smooth curve through the logo points (Catmull-Rom).
    nonisolated static func smoothLogo(at x: Double) -> Double {
        let keys = logoKeys
        var j = 0
        while j < keys.count - 2 && x > keys[j + 1].0 { j += 1 }
        let p0 = keys[max(j - 1, 0)].1
        let p1 = keys[j].1
        let p2 = keys[j + 1].1
        let p3 = keys[min(j + 2, keys.count - 1)].1
        let t = (x - keys[j].0) / (keys[j + 1].0 - keys[j].0)
        let a = 2 * p1
        let b = (-p0 + p2) * t
        let c = (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
        let d = (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t
        return 0.5 * (a + b + c + d)
    }
}

// MARK: - ==================== 0-A أهلا ====================

struct WelcomeView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        ZStack {
            WelcomeBackground()

            GeometryReader { geo in
                // 1 on the prototype phone, smaller or larger on other phones.
                let k = min(max(geo.size.height / Layout.designSafeHeight, 0.8), 1.15)

                VStack(alignment: .leading, spacing: 0) {
                    // Animated سلس logo across the full width
                    SalisLogoAnimation()
                        .frame(height: 220)
                        .padding(.top, 161 * k)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(L10n.App.name)
                            .font(AppFont.scaled(54))
                            .foregroundStyle(Color.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 62 * k)

                        Text(L10n.Welcome.message)
                            .font(AppFont.text(.callout))
                            .foregroundStyle(Color.textSecondary)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 20 * k)

                        // One row of chips; with large text they stack.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) { chips }
                            VStack(alignment: .leading, spacing: 8) { chips }
                        }
                        .padding(.top, 24 * k)
                    }
                    .padding(.horizontal, 26)

                    Spacer(minLength: 24)

                    BottomButton(title: L10n.Welcome.cta, hint: Text(L10n.Welcome.ctaHint)) {
                        viewModel.startTapped()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        // A fixed one-screen layout: allow large text, up to the first accessibility size.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var chips: some View {
        ForEach(viewModel.highlights) { item in
            TagChip(title: item.title, dot: item.color)
        }
    }
}

// MARK: - ==================== 0-B الدعاء ====================

struct PrayerView: View {
    let viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GlowBackground(variant: .prayer)

            GeometryReader { geo in
                let k = min(max(geo.size.height / Layout.designSafeHeight, 0.8), 1.15)

                VStack(spacing: 0) {
                    VStack(spacing: 25 * k) {
                        ForEach(viewModel.phrases) { phrase in
                            HStack(alignment: .center, spacing: 8) {
                                Text(phrase.text)
                                    .font(AppFont.text(.title, .bold))
                                    .foregroundStyle(Color.yellow500)
                                // Invisible right-to-left marks keep ﴿ ﴾ the right way round.
                                Text(verbatim: "\u{200F}﴿\(phrase.ayah)﴾\u{200F}")
                                    .font(AppFont.text(.subheadline))
                                    .foregroundStyle(Color.yellow600)
                                    .accessibilityHidden(true)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Text(L10n.Prayer.reference)
                        .font(AppFont.text(.footnote))
                        .foregroundStyle(Color.textHint)
                        .padding(.top, 49 * k)

                    Spacer(minLength: 0)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Layout.margin)
                .padding(.top, 209 * k)
                .opacity(viewModel.isVerseVisible ? 1 : 0)
                .offset(y: viewModel.isVerseVisible || reduceMotion ? 0 : 10)
                .animation(.easeOut(duration: reduceMotion ? 0.3 : 1.4), value: viewModel.isVerseVisible)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.prayerTapped()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text(L10n.Prayer.accessibilityHint))
        .accessibilityAction {
            viewModel.prayerTapped()
        }
        .onAppear {
            viewModel.prayerAppeared()
        }
    }
}

// MARK: - ==================== 0-C قبل ما نبدأ ====================

struct BeforeWeStartView: View {
    let viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.BeforeWeStart.title)
                        .font(AppFont.text(.subheadline, .bold))
                        .foregroundStyle(Color.yellow500)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.BeforeWeStart.subtitle)
                        .font(AppFont.text(.subheadline, .bold))
                        .foregroundStyle(Color.yellow500)
                }
                .padding(.top, 21)
                .padding(.horizontal, 30)

                // Cards with the timeline
                VStack(spacing: 18) {
                    ForEach(Array(viewModel.phrases.enumerated()), id: \.element.id) { index, phrase in
                        VerseRow(
                            phrase: phrase,
                            showPhrase: index < viewModel.visiblePhrases,
                            showMeaning: index < viewModel.visibleMeanings,
                            reduceMotion: reduceMotion
                        )
                    }
                }
                .background(alignment: .leading) {
                    Rectangle()
                        .fill(Color.indigo500)
                        .frame(width: 2)
                        .padding(.top, 47)
                        .padding(.bottom, 2)
                        .padding(.leading, 11)
                        .accessibilityHidden(true)
                }
                .padding(.top, 33)
                .padding(.leading, 30)
                .padding(.trailing, 44)
                .contentShape(Rectangle())
                .onTapGesture {
                    viewModel.showAllCards()
                }

                // Note
                Text(L10n.BeforeWeStart.note)
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 36)
                    .padding(.top, 27)
                    .padding(.bottom, 8)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(title: L10n.Common.continueAction, hint: Text(L10n.BeforeWeStart.continueHint)) {
                viewModel.beforeWeStartContinueTapped()
            }
        }
        .background {
            GlowBackground(variant: .reflection)
        }
        .onAppear {
            viewModel.cardsAppeared(showAllAtOnce: voiceOverEnabled)
        }
    }
}

private struct VerseRow: View {
    let phrase: VersePhrase
    let showPhrase: Bool
    let showMeaning: Bool
    let reduceMotion: Bool

    private let cardShape = RoundedRectangle(cornerRadius: 16, style: .continuous)
    private let markerShape = RoundedRectangle(cornerRadius: 7, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 24 pt yellow rounded square with a dark ring
            markerShape
                .fill(showPhrase ? Color.yellow500 : Color.navy700)
                .overlay(markerShape.stroke(Color.navy800, lineWidth: 3))
                .frame(width: 24, height: 24)
                .padding(.top, 35)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(phrase.text)
                    .font(AppFont.text(.title2, .bold))
                    .foregroundStyle(Color.yellow500)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(showPhrase ? 1 : 0)
                    .offset(y: showPhrase || reduceMotion ? 0 : 8)

                Text(phrase.meaning)
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(showMeaning ? 1 : 0)
                    .offset(y: showMeaning || reduceMotion ? 0 : 8)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 109, alignment: .topLeading)
            .background(
                cardShape
                    .fill(Color.cardSurface)
                    .overlay(cardShape.stroke(Color.indigo500, lineWidth: 1))
                    .opacity(showPhrase ? 1 : 0)
            )
        }
        .animation(.easeOut(duration: reduceMotion ? 0.3 : 0.7), value: showPhrase)
        .animation(.easeOut(duration: reduceMotion ? 0.3 : 0.7), value: showMeaning)
        .accessibilityElement(children: .combine)
        .accessibilityHidden(!showPhrase)
    }
}

// MARK: - ==================== 0-D حدد أهدافك ====================

struct GoalsView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.Goals.title)
                        .font(AppFont.text(.title2, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.Goals.subtitle)
                        .font(AppFont.text(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 37)
                .padding(.horizontal, 26)

                VStack(spacing: 15) {
                    ForEach(viewModel.goals) { goal in
                        GoalRow(goal: goal, isSelected: viewModel.isSelected(goal)) {
                            viewModel.toggle(goal)
                        }
                    }
                }
                .padding(.top, 44)
                .padding(.horizontal, Layout.margin)

                Text(L10n.Goals.counter(selected: viewModel.selectedGoals.count.arabicDigits,
                                        total: viewModel.goals.count.arabicDigits))
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textHint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)
                    .padding(.bottom, 8)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(
                title: L10n.Common.continueAction,
                hint: viewModel.canFinish ? nil : Text(L10n.Goals.disabledHint),
                isEnabled: viewModel.canFinish
            ) {
                viewModel.finishTapped()
            }
        }
        .background {
            GlowBackground(variant: .goals)
        }
    }
}

private struct GoalRow: View {
    let goal: Goal
    let isSelected: Bool
    let action: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // Number badge
                Text(verbatim: goal.position.arabicDigits)
                    .font(AppFont.text(.footnote, .bold))
                    .foregroundStyle(Color.navy800)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(goal.badgeColor))
                    .accessibilityHidden(true)

                Text(goal.title)
                    .font(AppFont.text(.subheadline, isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.textPrimary : Color.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Filled with a tick when selected, so it isn't shown by colour alone.
                GoalCheckbox(isOn: isSelected)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
            .background(shape.fill(Color.cardSurface))
            .overlay(
                shape.strokeBorder(isSelected ? Color.coral500 : Color.indigo500,
                                   lineWidth: isSelected ? 1.5 : 1)
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(isSelected ? L10n.Goals.selected : L10n.Goals.notSelected))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .sensoryFeedback(.selection, trigger: isSelected)
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

extension Goal {
    var badgeColor: Color {
        switch self {
        case .strategies: return Color.yellow500
        case .confidence: return Color.coral500
        case .dailyConversations: return Color.indigo200
        case .professional: return Color.indigo300
        case .consistency: return Color.yellow100
        }
    }
}

// MARK: - Previews

#Preview("Splash") {
    SplashView(startAt: SplashTimeline.end, onSkip: {}).salisPreview()
}

#Preview("Logo animation") {
    SalisLogoAnimation()
        .frame(height: 260)
        .background(Color.navy800)
}

#Preview("0-A") {
    WelcomeView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}

#Preview("0-B") {
    PrayerView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}

#Preview("0-C") {
    BeforeWeStartView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}

#Preview("0-D") {
    GoalsView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}
