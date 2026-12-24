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
    #if DEBUG
    @State private var showDebug = false
    #endif

    var body: some View {
        ZStack {
            PlayRoadView(
                travelled: viewModel.travelled,
                bumps: viewModel.bumps,
                nextBump: viewModel.nextBump,
                atBump: viewModel.state == .atBump,
                breath: viewModel.breathProgress
            )
            .ignoresSafeArea()

            VStack(spacing: SalisSpacing.sm) {
                topBar
                sentenceCard
                Spacer()
                statusCard
            }
            .padding(.horizontal, SalisSpacing.screenMargin)
            .padding(.bottom, SalisSpacing.md)

            #if DEBUG
            debugOverlay
            #endif

            if viewModel.isPaused { pauseOverlay }
        }
        .task {
            // Previews have no microphone: run the test mode (debug buttons) instead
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
            // Short pause so the player sees the last words turn orange
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                onFinished()
            }
        }
        .alert("تبي تخرج؟", isPresented: $showExitAlert) {
            Button(SalisButtonLabel.continuePlaying, role: .cancel) { viewModel.setPaused(false) }
            Button("اخرج", role: .destructive) { viewModel.stop(); onExit() }
        } message: {
            Text("تقدّمك في هذي اللعبة ما بينحفظ.")
        }
    }

    // MARK: - Top bar (exit, pause, progress, points)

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
                Text("\(viewModel.points)")
                    .font(SalisFont.secondary.weight(.semibold))
                    .monospacedDigit()
                Image(systemName: "star.fill")
            }
            .foregroundStyle(Color("Yellow500"))
            .padding(.horizontal, SalisSpacing.sm)
            .frame(minHeight: SalisSize.iconButton)
            .background(Color("Indigo500").opacity(0.45), in: Capsule())
            .overlay(Capsule().stroke(Color("Indigo500"), lineWidth: SalisBorder.regular))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("النقاط \(viewModel.points)")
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

    // MARK: - Sentence (words turn orange when the car reaches them)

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

        for (i, word) in viewModel.words.enumerated() {
            var part = AttributedString(word + " ")
            if i < reached {
                part.foregroundColor = Color("Coral500")        // reached
            } else if i == reached && driving {
                part.foregroundColor = Color("Indigo50")        // current word
                part.underlineStyle = .single
            } else {
                part.foregroundColor = upcoming
            }
            result += part

            // Bump marker after the word that precedes a bump
            if let b = viewModel.bumpAfterWord.firstIndex(of: i) {
                var mark = AttributedString(" 🌬 خذ نفس  ")
                mark.font = .system(.callout, weight: .bold)
                if b < viewModel.nextBump {
                    mark.foregroundColor = Color("Coral500")
                } else if b == viewModel.nextBump && viewModel.state == .atBump {
                    mark.foregroundColor = Color("Coral500")
                    mark.underlineStyle = .single
                } else {
                    mark.foregroundColor = upcoming
                }
                result += mark
            }
        }
        return result
    }

    // MARK: - Status card (what to do now + breath gauge)

    private var statusCard: some View {
        HStack(spacing: SalisSpacing.md) {
            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text(statusTitle)
                    .font(SalisFont.secondary.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                Text(viewModel.message ?? viewModel.hint ?? " ")
                    .font(SalisFont.caption)
                    .foregroundStyle(viewModel.message == nil ? Color("Indigo100") : Color("Coral400"))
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
        case .atBump:       return "خذ نفس"
        case .sentenceDone: return "أحسنت!"
        case .finished:     return "خلّصت!"
        }
    }

    // MARK: - Pause overlay

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: SalisSpacing.md) {
                Text("اللعبة متوقفة")
                    .font(SalisFont.title)
                    .foregroundStyle(Color("Indigo50"))
                Button { viewModel.setPaused(false) } label: {
                    Text(SalisButtonLabel.continuePlaying)
                        .font(SalisFont.button)
                        .foregroundStyle(Color("Navy800"))
                        .padding(.horizontal, SalisSpacing.xxl)
                        .frame(height: SalisSize.primaryButtonHeight)
                        .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                }
            }
        }
    }

    // MARK: - Debug (debug builds only): small bug button opens the tuning panel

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
        return VStack(alignment: .leading, spacing: 4) {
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
        .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: SalisRadius.badge))
    }
    #endif
}

// MARK: - Small components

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

// Ring: fills while the player breathes at a bump; otherwise shows a mic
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

// MARK: - The moving road (simple perspective)

private struct PlayRoadView: View {
    let travelled: CGFloat
    let bumps: [CGFloat]
    let nextBump: Int
    let atBump: Bool
    let breath: Double

    private let focal: CGFloat = 260          // bigger = flatter perspective
    private let noseOffset: CGFloat = 90      // a stopped bump sits this far ahead of the car

    // Scale of something d units ahead of the car (1 at the car, 0 at the horizon)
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

                // Sun with a soft halo, partly behind the hills
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: w * 0.34, height: w * 0.34)
                    .position(x: w * 0.70, y: horizon - w * 0.01)
                Circle()
                    .fill(Color("Yellow500"))
                    .frame(width: w * 0.24, height: w * 0.24)
                    .position(x: w * 0.70, y: horizon - w * 0.01)

                // Three stacked waves: light, dark, then black like the road
                wave(color: Color("Indigo500"), top: wavesTop, w: w, h: h)
                wave(color: Color("GlowTop"), top: wavesTop + h * 0.03, w: w, h: h)
                wave(color: Color("GameBlack"), top: wavesTop + h * 0.065, w: w, h: h)

                // Road edges
                Path { p in
                    p.move(to: CGPoint(x: cx, y: horizon))
                    p.addLine(to: CGPoint(x: cx + roadHalfAtCar * bottomScale, y: h))
                    p.move(to: CGPoint(x: cx, y: horizon))
                    p.addLine(to: CGPoint(x: cx - roadHalfAtCar * bottomScale, y: h))
                }
                .stroke(Color("Yellow500").opacity(0.85), lineWidth: 2)

                // Center dashes
                ForEach(0..<70, id: \.self) { k in
                    let d = CGFloat(k) * 70 - travelled
                    let s = scale(d)
                    Capsule()
                        .fill(.white.opacity(0.85))
                        .frame(width: 4 * s, height: 34 * s)
                        .position(x: cx, y: screenY(s, horizon, carY))
                        .opacity(d > -focal * 0.5 && d < 1400 ? 1 : 0)
                }

                // Bumps
                ForEach(Array(bumps.enumerated()), id: \.offset) { i, pos in
                    let d = pos - travelled + noseOffset
                    let s = scale(d)
                    BumpBand(width: roadHalfAtCar * 2 * s * 0.92, height: 18 * s,
                             active: atBump && i == nextBump,
                             breath: i == nextBump ? breath : 0)
                        .position(x: cx, y: screenY(s, horizon, carY))
                        .opacity(d > -focal * 0.5 && d < 1400 ? 1 : 0)
                }

                CarShape()
                    .frame(width: w * 0.26, height: w * 0.23)
                    .position(x: cx, y: carY)
            }
        }
        .environment(\.layoutDirection, .leftToRight)   // fixed left/right positions
        .accessibilityHidden(true)
    }

    // A wide valley: high at both screen edges, lowest at the road
    private func wave(color: Color, top: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        ValleyShape(depth: h * 0.035)
            .fill(color)
            .frame(width: w, height: h - top)
            .position(x: w / 2, y: top + (h - top) / 2)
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

    var body: some View {
        ZStack {
            // Wide yellow blocks separated by thin purple ones, like the design
            HStack(spacing: 0) {
                ForEach(0..<19, id: \.self) { i in
                    Rectangle()
                        .fill(i.isMultiple(of: 2) ? Color("Yellow500") : Color("Indigo500"))
                        .frame(width: max(width, 1) * (i.isMultiple(of: 2) ? 0.072 : 0.03))
                }
            }
            .frame(height: max(height, 1))

            if active {
                Circle()
                    .stroke(Color("Indigo50").opacity(0.85), lineWidth: 3)
                    .frame(width: 30 + 50 * breath, height: 30 + 50 * breath)
                    .offset(y: -50)
            }
        }
    }
}

#Preview {
    CarGameView(viewModel: CarGameViewModel())
        .environment(\.layoutDirection, .rightToLeft)
}
