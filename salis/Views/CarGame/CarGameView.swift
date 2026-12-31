//
//  CarGameView.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import SwiftUI

struct CarGameView: View {
    let viewModel: CarGameViewModel
    var onFinished: () -> Void = {}
    var onExit: () -> Void = {}

    @State private var showExitAlert = false
    @State private var flyingStars: [FlyingStar] = []
    @State private var pillScale: CGFloat = 1
    @State private var displayedStars = 0
    #if DEBUG
    @State private var showDebug = false
    private let showsDebugTools = false
    #endif

    var body: some View {
        ZStack {
            PlayRoadView(
                travelled: viewModel.travelled,
                bumps: viewModel.bumps,
                nextBump: viewModel.nextBump,
                atBump: viewModel.state == .atBump,
                breath: (viewModel.liveDB - viewModel.floorDB) / 30,
                nudge: viewModel.speakNudge,
                stalledWord: viewModel.stalledWord
            )
            .ignoresSafeArea()

            VStack(spacing: SalisSpacing.sm) {
                topBar
                    .zIndex(1)
                sentenceCard
                Spacer()
                statusCard
            }
            .padding(.horizontal, SalisSpacing.screenMargin)
            .padding(.bottom, SalisSpacing.md)

            if let number = viewModel.countdownNumber {
                VStack(spacing: SalisSpacing.sm) {
                    Text("استعد")
                        .font(.system(.title3, weight: .semibold))
                        .foregroundStyle(Color("Indigo50"))
                    Text("\(number)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText(countsDown: true))
                        .frame(width: 130, height: 130)
                        .background(Circle().fill(Color("Indigo500")))
                        .overlay(Circle().stroke(Color("Yellow500"), lineWidth: 4))
                }
                .animation(.easeInOut(duration: 0.3), value: number)
                .allowsHitTesting(false)
            }

            #if DEBUG
            if showsDebugTools { debugOverlay }
            #endif

            if viewModel.isPaused {
                if showExitAlert { exitOverlay } else { pauseOverlay }
            }
        }
        .onAppear { displayedStars = viewModel.points }
        .onChange(of: viewModel.points) { old, new in
            if new < old { displayedStars = 0 }
        }
        .onChange(of: viewModel.rewardTick) { _, _ in
            launchStars(viewModel.rewardCount)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.speakNudge)
        .sensoryFeedback(.success, trigger: displayedStars) { old, new in
            new > old
        }
        .task {

            if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
                #if DEBUG
                viewModel.debugStart()
                #endif
            } else {
                await viewModel.startGame()
            }
        }
        .onDisappear { viewModel.stop() }
        .onChange(of: viewModel.state) { _, newState in
            guard newState == .finished else { return }

            Task {
                try? await Task.sleep(for: .seconds(0.5))
                onFinished()
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: SalisSpacing.sm) {
            roundButton(icon: "rectangle.portrait.and.arrow.right", label: "خروج") {
                viewModel.setPaused(true)
                showExitAlert = true
            }
            roundButton(icon: "pause.fill", label: "إيقاف مؤقت") {
                viewModel.setPaused(true)
            }
            ProgressTrack(progress: viewModel.progress)
                .frame(height: 16)
            HStack(spacing: SalisSpacing.xxs) {
                Text("\(displayedStars)/\(viewModel.sentenceCount)")
                    .font(SalisFont.secondary.weight(.semibold))
                    .monospacedDigit()
                Image(systemName: "star.fill")
            }
            .foregroundStyle(Color("Yellow500"))
            .padding(.horizontal, SalisSpacing.sm)
            .frame(minHeight: SalisSize.iconButton)
            .background(Color("Indigo500").opacity(0.45), in: Capsule())
            .overlay(Capsule().stroke(Color("Indigo500"), lineWidth: SalisBorder.regular))
            .scaleEffect(pillScale)
            .overlay {
                ForEach(flyingStars) { star in
                    FlyingStarView {
                        flyingStars.removeAll { $0.id == star.id }
                        displayedStars += 1
                        pulsePill()
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(displayedStars) من \(viewModel.sentenceCount) نجوم")
        }
    }

    private func launchStars(_ count: Int) {
        guard count > 0 else { return }
        for index in 0..<count {
            Task {
                try? await Task.sleep(for: .milliseconds(index * 280))
                flyingStars.append(FlyingStar())
            }
        }
    }

    private func pulsePill() {
        withAnimation(.spring(duration: 0.2)) { pillScale = 1.25 }
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(.spring(duration: 0.25)) { pillScale = 1 }
        }
    }

    private func roundButton(icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: SalisIcon.regular, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
        }
        .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
        .accessibilityLabel(label)
    }

    private var sentenceCard: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text("الجملة \(viewModel.sentenceIndex + 1) من \(viewModel.sentenceCount)")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo50"))
            Text(sentence)
                .font(.system(.title2, weight: .bold))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("انطق كل كلمة كاملة، وخذ وقتك.")
                .font(.system(.caption2))
                .foregroundStyle(Color("Indigo200"))
        }
        .padding(SalisSpacing.cardPadding)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(viewModel.words.joined(separator: " ")))
    }

    private var sentence: AttributedString {
        var result = AttributedString()
        let reached = viewModel.reachedCount
        let driving = viewModel.state == .driving
        let upcoming = Color("Indigo50").opacity(0.4)

        func marker(_ b: Int) -> AttributedString {
            var mark = AttributedString(" 🌬 ")
            mark.font = .system(.callout, weight: .bold)
            if b < viewModel.nextBump {
                mark.foregroundColor = Color("Coral500")
            } else if b == viewModel.nextBump && viewModel.state == .atBump {
                mark.foregroundColor = Color("Coral500")
                mark.underlineStyle = .single
            } else {
                mark.foregroundColor = upcoming
            }
            return mark
        }

        if let b = viewModel.bumpAfterWord.firstIndex(of: -1) {
            result += marker(b)
        }

        for (i, word) in viewModel.words.enumerated() {
            var part = AttributedString(word + " ")
            if i < reached {
                part.foregroundColor = Color("Coral500")
            } else if i == reached && driving {
                part.foregroundColor = Color("Indigo50")
                part.underlineStyle = .single
            } else {
                part.foregroundColor = upcoming
            }
            result += part

            if let b = viewModel.bumpAfterWord.firstIndex(of: i) {
                result += marker(b)
            }
        }
        return result
    }

    private var statusCard: some View {
        HStack(spacing: SalisSpacing.md) {
            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text(statusTitle)
                    .font(SalisFont.secondary.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                Text(viewModel.message ?? viewModel.hint ?? " ")
                    .font(SalisFont.caption)
                    .foregroundStyle(viewModel.message == nil ? Color("Indigo50") : Color("Coral400"))
                    .fixedSize(horizontal: false, vertical: true)
                if viewModel.isRunning {
                    Text("الميكروفون نشط")
                        .font(.system(.caption2))
                        .foregroundStyle(Color("Indigo200"))
                }
            }
            Spacer(minLength: 0)
            StatusGauge(progress: viewModel.breathProgress,
                        isBreath: viewModel.state == .atBump,
                        isSpeaking: viewModel.isMoving)
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .combine)
    }

    private var statusTitle: LocalizedStringKey {
        switch viewModel.state {
        case .idle:         return "جاهز"
        case .calibrating:  return "اهدأ لحظة"
        case .driving:      return "تكلّم بوضوح"
        case .atBump:       return "شهيق ثم زفير"
        case .sentenceDone: return "أحسنت!"
        case .finished:     return "خلّصت!"
        }
    }

    private var exitOverlay: some View {
        carDialog(
            icon: "rectangle.portrait.and.arrow.right",
            title: "تبي تطلع؟",
            message: "بتشوف نتيجتك لين هنا.",
            stayTitle: "بكمل اللعبة",
            onStay: {
                showExitAlert = false
                viewModel.setPaused(false)
            },
            otherTitle: "بطلع",
            otherColor: Color("Coral400"),
            onOther: {
                showExitAlert = false
                viewModel.stop()
                onExit()
            }
        )
    }

    private var pauseOverlay: some View {
        carDialog(
            icon: "pause.fill",
            title: "اللعبة متوقفة",
            message: nil,
            stayTitle: "بكمل اللعبة",
            onStay: { viewModel.setPaused(false) },
            otherTitle: "بعيد اللعبة",
            otherColor: Color("Indigo50"),
            onOther: { Task { await viewModel.restart() } }
        )
    }

    private func carDialog(icon: String, title: LocalizedStringKey, message: LocalizedStringKey?,
                           stayTitle: LocalizedStringKey, onStay: @escaping () -> Void,
                           otherTitle: LocalizedStringKey, otherColor: Color,
                           onOther: @escaping () -> Void) -> some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture(perform: onStay)
                .accessibilityHidden(true)

            VStack(spacing: SalisSpacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color("Indigo200"))
                    .frame(width: 72, height: 72)
                    .background(Color("Indigo500").opacity(0.35), in: Circle())
                    .accessibilityHidden(true)

                VStack(spacing: SalisSpacing.xs) {
                    Text(title)
                        .font(SalisFont.title)
                        .foregroundStyle(Color("Indigo50"))
                        .multilineTextAlignment(.center)
                    if let message {
                        Text(message)
                            .font(SalisFont.caption)
                            .foregroundStyle(Color("Indigo200"))
                            .multilineTextAlignment(.center)
                    }
                }

                Button(action: onStay) {
                    Text(stayTitle)
                        .font(SalisFont.button)
                        .foregroundStyle(Color("Navy800"))
                        .frame(maxWidth: .infinity)
                        .frame(height: SalisSize.primaryButtonHeight)
                        .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                }
                .padding(.top, SalisSpacing.xs)

                Button(action: onOther) {
                    Text(otherTitle)
                        .font(SalisFont.button)
                        .foregroundStyle(otherColor)
                        .frame(maxWidth: .infinity)
                        .frame(height: SalisSize.minTouchTarget)
                }
            }
            .padding(.horizontal, SalisSpacing.xl)
            .padding(.top, SalisSpacing.xxl)
            .padding(.bottom, SalisSpacing.md)
            .background(Color("Navy700"), in: RoundedRectangle(cornerRadius: SalisRadius.sheet))
            .overlay(
                RoundedRectangle(cornerRadius: SalisRadius.sheet)
                    .strokeBorder(Color("Indigo500"), lineWidth: SalisBorder.regular)
            )
            .padding(.horizontal, SalisSpacing.screenMargin)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
        }
    }

    #if DEBUG
    private var debugOverlay: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { showDebug.toggle() } label: {
                Image(systemName: "ladybug")
                    .padding(8)
                    .background(Color.black.opacity(0.6), in: Circle())
                    .foregroundStyle(Color("Indigo200"))
            }
            if showDebug { debugPanel }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(.horizontal, 8)
        .padding(.bottom, 170)
    }

    private var debugPanel: some View {
        let vm = viewModel
        let lo = -80.0, hi = 0.0
        func frac(_ db: Double) -> Double { min(max((db - lo) / (hi - lo), 0), 1) }
        let barColor: Color = vm.classText == "نفَس" ? .cyan : (vm.classText == "صوت" ? .green : .gray)
        return VStack(alignment: .leading, spacing: 4) {

            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.25))
                    Capsule().fill(barColor).frame(width: g.size.width * frac(vm.liveDB))
                    Rectangle().fill(Color.yellow).frame(width: 2).offset(x: g.size.width * frac(vm.floorDB))
                    Rectangle().fill(Color.red).frame(width: 2).offset(x: g.size.width * frac(vm.voiceDB))
                }
            }
            .frame(height: 12)
            .environment(\.layoutDirection, .leftToRight)
            Text("\(vm.classText) · مستوى \(Int(vm.liveDB)) · دورية \(String(format: "%.2f", vm.periodicity)) · ضوضاء \(Int(vm.floorDB)) · هواء +\(Int(vm.hiMargin))")
                .font(.caption2.monospacedDigit())
            if vm.recognitionOn {
                Text("سمعت: \(vm.heard.isEmpty ? "…" : vm.heard)").font(.caption2)
                Text("حالة التعرف: \(vm.speechStatus)").font(.caption2)
            }
            HStack {
                Button("بدون مايك") { vm.debugStart() }
                Text("أتكلم (اضغط)")
                    .padding(8).background(Color.blue.opacity(0.3), in: Capsule())
                    .onLongPressGesture(minimumDuration: 0, maximumDistance: 200, perform: {},
                                        onPressingChanged: { vm.debugHold = $0 })
                Text("أتنفس (اضغط)")
                    .padding(8).background(Color.cyan.opacity(0.3), in: Capsule())
                    .onLongPressGesture(minimumDuration: 0, maximumDistance: 200, perform: {},
                                        onPressingChanged: { vm.debugBreath = $0 })
            }
            .font(.caption)
        }
        .foregroundStyle(Color("Indigo50"))
        .padding(SalisSpacing.xs)
        .frame(maxWidth: 300)
        .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: SalisRadius.badge))
    }
    #endif
}

private struct ProgressTrack: View {
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color("Indigo500").opacity(0.6))
                Capsule()
                    .fill(Color("Yellow500"))
                    .frame(width: max(geo.size.width * progress, 16))
                    .overlay(alignment: .trailing) {
                        Circle().fill(Color("Coral500")).frame(width: 16, height: 16)
                    }
                    .animation(.easeInOut(duration: 0.5), value: progress)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("تقدّم اللعبة")
        .accessibilityValue("\(Int(progress * 100)) بالمئة")
    }
}

private struct StatusGauge: View {
    let progress: Double
    let isBreath: Bool
    let isSpeaking: Bool

    var body: some View {
        ZStack {
            Circle().stroke(Color("Indigo500"), lineWidth: 6)
            Circle()
                .trim(from: 0, to: isBreath ? progress : 0)
                .stroke(Color("Yellow500"), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: isBreath ? "wind" : "mic.fill")
                .font(.system(size: SalisIcon.regular))
                .foregroundStyle(isSpeaking || isBreath ? Color("Yellow500") : Color("Indigo200"))
        }
        .frame(width: 52, height: 52)
        .accessibilityHidden(true)
    }
}

private struct PlayRoadView: View {
    let travelled: CGFloat
    let bumps: [CGFloat]
    let nextBump: Int
    let atBump: Bool
    let breath: Double
    let nudge: Int
    var stalledWord: String? = nil

    private let focal: CGFloat = 260
    private let noseOffset: CGFloat = 50

    private func scale(_ d: CGFloat) -> CGFloat { 1 / (1 + max(d, -focal * 0.6) / focal) }

    private func screenY(_ s: CGFloat, _ horizon: CGFloat, _ carY: CGFloat) -> CGFloat {
        horizon + (carY - horizon) * s
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let horizon = h * 0.41
            let carY = h * 0.77
            let cx = w / 2
            let roadHalfAtCar = w * 0.36
            let bottomScale = (h - horizon) / (carY - horizon)
            let wavesTop = horizon - h * 0.035

            ZStack {
                Color("GameBlack")

                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: w * 0.34, height: w * 0.34)
                    .position(x: w * 0.70, y: horizon - w * 0.01)
                Circle()
                    .fill(Color("Yellow500"))
                    .frame(width: w * 0.24, height: w * 0.24)
                    .position(x: w * 0.70, y: horizon - w * 0.01)

                wave(color: Color("Indigo500"), top: wavesTop, w: w, h: h)
                wave(color: Color("GlowTop"), top: wavesTop + h * 0.03, w: w, h: h)
                wave(color: Color("GameBlack"), top: wavesTop + h * 0.065, w: w, h: h)

                Path { p in
                    p.move(to: CGPoint(x: cx, y: horizon))
                    p.addLine(to: CGPoint(x: cx + roadHalfAtCar * bottomScale, y: h))
                    p.move(to: CGPoint(x: cx, y: horizon))
                    p.addLine(to: CGPoint(x: cx - roadHalfAtCar * bottomScale, y: h))
                }
                .stroke(Color("Yellow500").opacity(0.85), lineWidth: 2)

                ForEach(0..<70, id: \.self) { k in
                    let d = CGFloat(k) * 70 - travelled
                    let s = scale(d)
                    Capsule()
                        .fill(.white.opacity(0.85))
                        .frame(width: 4 * s, height: 34 * s)
                        .position(x: cx, y: screenY(s, horizon, carY))
                        .opacity(d > -focal * 0.5 && d < 1400 ? 1 : 0)
                }

                ForEach(Array(bumps.enumerated()), id: \.offset) { i, pos in
                    let d = pos - travelled + noseOffset
                    let s = scale(d)
                    BumpBand(width: roadHalfAtCar * 2 * s * 0.92, height: 18 * s,
                             active: atBump && i == nextBump,
                             breath: i == nextBump ? breath : 0,
                             nudge: nudge)
                        .position(x: cx, y: screenY(s, horizon, carY))
                        .opacity(d > -focal * 0.5 && d < 1400 ? 1 : 0)
                }

                CarShape()
                    .frame(width: w * 0.26, height: w * 0.23)
                    .position(x: cx, y: carY)

                if let word = stalledWord {
                    StalledWordPill(word: word, nudge: nudge)
                        .position(x: cx, y: tagY(horizon: horizon, carY: carY))
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    /// نفس مكان لوحة «شهيق ثم زفير» عند المطب: فوق خط المطب اللي عند مقدمة السيارة
    private func tagY(horizon: CGFloat, carY: CGFloat) -> CGFloat {
        let s = scale(noseOffset)
        return screenY(s, horizon, carY) - (18 * s / 2) - 28
    }

    private func wave(color: Color, top: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        ValleyShape(depth: h * 0.035)
            .fill(color)
            .frame(width: w, height: h - top)
            .position(x: w / 2, y: top + (h - top) / 2)
    }
}

/// الكلمة اللي وقف عندها: لوحة صفراء بنفس شكل ومكان لوحة «شهيق ثم زفير»، وتهتز مع الاهتزاز
private struct StalledWordPill: View {
    let word: String
    let nudge: Int

    var body: some View {
        Text(verbatim: word)
            .font(SalisFont.secondary.weight(.bold))
            .foregroundStyle(Color("Navy800"))
            .padding(.horizontal, SalisSpacing.sm)
            .padding(.vertical, SalisSpacing.xs)
            .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            .fixedSize()
            .keyframeAnimator(initialValue: CGFloat(0), trigger: nudge) { content, x in
                content.offset(x: x)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(12, duration: 0.05)
                    LinearKeyframe(-12, duration: 0.1)
                    LinearKeyframe(8, duration: 0.1)
                    LinearKeyframe(-8, duration: 0.1)
                    LinearKeyframe(0, duration: 0.05)
                }
            }
    }
}

private struct ValleyShape: Shape {
    let depth: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY),
                       control: CGPoint(x: r.midX, y: r.minY + depth * 2))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private struct BumpBand: View {
    let width: CGFloat
    let height: CGFloat
    let active: Bool
    let breath: Double
    let nudge: Int

    var body: some View {
        ZStack {

            HStack(spacing: 0) {
                ForEach(0..<19, id: \.self) { i in
                    Rectangle()
                        .fill(i.isMultiple(of: 2) ? Color("Yellow500") : Color("Indigo500"))
                        .frame(width: max(width, 1) * (i.isMultiple(of: 2) ? 0.072 : 0.03))
                }
            }
            .frame(height: max(height, 1))

            if active {
                Text("شهيق ثم زفير")
                    .font(SalisFont.caption.weight(.bold))
                    .foregroundStyle(Color("Navy800"))
                    .padding(.horizontal, SalisSpacing.sm)
                    .padding(.vertical, SalisSpacing.xs)
                    .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    .fixedSize()
                    .keyframeAnimator(initialValue: CGFloat(0), trigger: nudge) { content, x in
                        content.offset(x: x)
                    } keyframes: { _ in
                        KeyframeTrack {
                            LinearKeyframe(12, duration: 0.05)
                            LinearKeyframe(-12, duration: 0.1)
                            LinearKeyframe(8, duration: 0.1)
                            LinearKeyframe(-8, duration: 0.1)
                            LinearKeyframe(0, duration: 0.05)
                        }
                    }
                    .offset(y: -(max(height, 1) / 2) - 28)
                    .transition(.opacity)
            }

        }
    }
}

#Preview {
    CarGameView(viewModel: CarGameViewModel())
        .environment(\.layoutDirection, .rightToLeft)
}

private struct FlyingStar: Identifiable {
    let id = UUID()
}

private struct FlyingStarView: View {
    let onDone: () -> Void

    @State private var arrived = false

    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: 40))
            .foregroundStyle(Color("Yellow500"))
            .shadow(color: Color("Yellow500").opacity(0.6), radius: 10)
            .scaleEffect(arrived ? 0.5 : 1.4)
            .opacity(arrived ? 0.8 : 1)
            .offset(y: arrived ? 0 : 320)
            .onAppear {
                withAnimation(.easeIn(duration: 0.85), completionCriteria: .logicallyComplete) {
                    arrived = true
                } completion: {
                    onDone()
                }
            }
    }
}
