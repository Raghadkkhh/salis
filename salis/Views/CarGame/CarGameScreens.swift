//
//  CarGameScreens.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import AVKit
import Combine
import SwiftUI

enum CarRoute: Hashable {
    case intro
    case tutorial(startsGame: Bool)
    case game, result, feedback
}

struct CarGameFlow: View {

    static let showsPicker = false

    @State private var viewModel = CarGameViewModel()
    @State private var path: [CarRoute] = []

    var onClose: (() -> Void)? = nil

    var body: some View {
        NavigationStack(path: $path) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: CarRoute.self) { route in
                    destination(for: route)
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationBarBackButtonHidden(true)
                }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .onAppear {
            viewModel.onStarEarned = {
                DailyActivity.recordPractice()
                GameStars.addSentences(1)
            }
        }
    }

    @ViewBuilder
    private var root: some View {
        if Self.showsPicker {
            CarGamePickerView(
                onPlayNormal: {
                    viewModel.selectedSentenceID = nil
                    path = [.game]
                },
                onPlaySentence: { id in
                    viewModel.selectedSentenceID = id
                    path = [.game]
                },
                onOpenIntro: {
                    viewModel.selectedSentenceID = nil
                    path = [.intro]
                }
            )
        } else {
            introView(onBack: onClose)
        }
    }

    private func introView(onBack: (() -> Void)?) -> some View {
        CarGameIntroView(
            onStart: {
                viewModel.selectedSentenceID = nil
                path.append(.tutorial(startsGame: true))
            },
            onShowTutorial: { path.append(.tutorial(startsGame: false)) },
            onBack: onBack
        )
    }

    private func leaveGame() {
        viewModel.clearRecordings()
        if let onClose {
            onClose()
        } else {
            path = []
        }
    }

    @ViewBuilder
    private func destination(for route: CarRoute) -> some View {
        switch route {
        case .intro:
            introView(onBack: { path = [] })
        case .tutorial(let startsGame):
            CarTutorialView(
                showsStartButton: startsGame,
                onStart: { path = [.game] },
                onClose: { path.removeLast() }
            )
        case .game:
            CarGameView(
                viewModel: viewModel,
                onFinished: {
                    DailyActivity.recordPractice()
                    if viewModel.isSingleSentence { path = [] } else { path.append(.result) }
                },
                onExit: { path.append(.result) }
            )
        case .result:
            CarResultView(
                viewModel: viewModel,
                onFeedback: { path.append(.feedback) },
                onPlayAgain: { path = [.game] },
                onClose: { leaveGame() }
            )
        case .feedback:
            CarFeedbackView(
                sentences: viewModel.sentences,
                userRecordings: viewModel.userRecordings,
                onDone: { leaveGame() }
            )
        }
    }
}

struct CarGamePickerView: View {

    var onPlayNormal: () -> Void
    var onPlaySentence: (String) -> Void
    var onOpenIntro: () -> Void

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: SalisSpacing.md) {
                    Text("اختر جملة")
                        .font(SalisFont.title)
                        .foregroundStyle(Color("Indigo50"))

                    Button(action: onPlayNormal) {
                        Text("لعبة عادية (٣ جمل)")
                            .font(SalisFont.button)
                            .foregroundStyle(Color("Navy800"))
                            .frame(maxWidth: .infinity)
                            .frame(height: SalisSize.primaryButtonHeight)
                            .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    }

                    Button(action: onOpenIntro) {
                        Text("شاشة البداية")
                            .font(SalisFont.button)
                            .foregroundStyle(Color("Indigo50"))
                            .frame(maxWidth: .infinity)
                            .frame(height: SalisSize.primaryButtonHeight)
                            .overlay(
                                RoundedRectangle(cornerRadius: SalisRadius.button)
                                    .stroke(Color("Indigo300"), lineWidth: SalisBorder.regular)
                            )
                    }

                    VStack(spacing: SalisSpacing.sm) {
                        ForEach(Array(GameSentence.pool.enumerated()), id: \.element.id) { index, item in
                            Button { onPlaySentence(item.id) } label: {
                                HStack(spacing: SalisSpacing.sm) {
                                    Text("\(index + 1)")
                                        .font(SalisFont.secondary.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(Color("Navy800"))
                                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                                        .background(Color("Yellow500"), in: Circle())
                                    Text(item.phrases.joined(separator: "  |  "))
                                        .font(SalisFont.secondary)
                                        .foregroundStyle(Color("Indigo50"))
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(SalisSpacing.sm)
                                .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
                                .overlay(
                                    RoundedRectangle(cornerRadius: SalisRadius.card)
                                        .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                                )
                            }
                            .buttonStyle(GroupTapStyle())
                        }
                    }
                }
                .padding(.horizontal, SalisSpacing.screenMargin)
                .padding(.vertical, SalisSpacing.lg)
            }
        }
    }
}

#Preview {
    CarGameFlow()
}

struct CarGameIntroView: View {

    var onStart: () -> Void = {}
    var onShowTutorial: () -> Void = {}
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack(alignment: .bottom) {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: 0) {
                RoadSceneView()
                    .frame(height: 300)
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            sheet
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .topLeading) { backButton }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var backButton: some View {

        Button { onBack?() } label: {
            Image(systemName: "chevron.right")
                .font(.system(size: SalisIcon.regular, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(Color.white.opacity(0.15), in: Circle())
        }
        .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
        .padding(.top, SalisSpacing.xs)
        .padding(.horizontal, SalisSpacing.screenMargin)
        .accessibilityLabel("رجوع")
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                    Text("طريق الجُمل")
                        .font(.system(.title, weight: .bold))
                        .foregroundStyle(Color("Indigo50"))
                    Text("\(CarGameIntroContent.sentencesCount) جُمل")
                        .font(.system(.footnote))
                        .foregroundStyle(Color("Indigo200"))
                }
                Spacer()
            }

            HStack(spacing: SalisSpacing.gutter) {
                ForEach(CarGameIntroContent.strategies) { StrategyCard(info: $0) }
            }
            .padding(.top, SalisSpacing.lg)

            VStack(alignment: .leading, spacing: SalisSpacing.md) {
                Text("كيف تلعب؟")
                    .font(.system(.callout, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                HStack(alignment: .top, spacing: SalisSpacing.gutter) {
                    ForEach(CarGameIntroContent.steps) { StepView(step: $0) }
                }
            }
            .padding(.top, SalisSpacing.xl)

            Spacer(minLength: SalisSpacing.md)

            Button(action: onStart) {
                Text(SalisButtonLabel.start)
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"),
                                in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .padding(.top, SalisSpacing.xl)
        .padding(.bottom, SalisSpacing.xxl)
        .frame(maxWidth: .infinity)
        .frame(maxHeight: 590)
        .background(
            Color("Navy800")
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet,
                                                  topTrailingRadius: SalisRadius.sheet))
                .ignoresSafeArea(edges: .bottom)
        )
    }
}


private extension View {
    @ViewBuilder
    func salisGlassCapsule() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(Color("Indigo500").opacity(0.35)).interactive(), in: Capsule())
        } else {
            self
                .background(Color("Indigo500").opacity(0.5), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
    }
}

private enum StrategyCardSpacing {
    static let height: CGFloat = 154
    static let iconToTitle: CGFloat = 18.6
    static let titleToDetail: CGFloat = 8
}

private struct StrategyCard: View {
    let info: StrategyInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StrategyIcon(info: info)
                .frame(maxWidth: .infinity)
            Text(info.title)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .lineLimit(2, reservesSpace: true)
                .padding(.top, StrategyCardSpacing.iconToTitle)
            Text(info.detail)
                .font(.system(.caption))
                .lineSpacing(2)
                .foregroundStyle(Color("Indigo200"))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, StrategyCardSpacing.titleToDetail)
        }
        .padding(SalisSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: StrategyCardSpacing.height, alignment: .top)
        .background(Color("CardSurface"),
                    in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .combine)
    }
}

private struct StrategyIcon: View {
    let info: StrategyInfo

    var body: some View {
        Group {
            if UIImage(named: info.assetName) != nil {
                Image(info.assetName)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: info.icon)
                    .font(.system(size: 24, weight: .regular))
            }
        }
        .foregroundStyle(Color("Yellow500"))
        .frame(width: 52, height: 19)
    }
}

private struct StepView: View {
    let step: HowToStep

    var body: some View {
        VStack(spacing: 0) {
            Text("\(step.number)")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 32, height: 32)
                .background(Color("Indigo400"), in: Circle())
            Text(step.title)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .multilineTextAlignment(.center)
                .padding(.top, SalisSpacing.sm)
            Text(step.detail)
                .font(.system(.caption))
                .foregroundStyle(Color("Indigo200"))
                .multilineTextAlignment(.center)
                .padding(.top, SalisSpacing.xxs)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("الخطوة \(step.number): \(String(localized: step.title)) \(String(localized: step.detail))"))
    }
}

#Preview {
    CarGameIntroView()
}

struct RoadSceneView: View {
    var showsCar = true

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                Color("GameBlack")

                Circle()
                    .fill(Color("Yellow500"))
                    .frame(width: w * 0.15, height: w * 0.15)
                    .position(x: w * 0.24, y: h * 0.50)

                HillsShape()
                    .fill(Color("Indigo500"))
                    .frame(height: h * 0.55)
                    .position(x: w / 2, y: h * 0.70)

                HillsShape()
                    .fill(Color("GlowTop"))
                    .frame(height: h * 0.5)
                    .position(x: w / 2, y: h * 0.75)

                LinearGradient(
                    stops: [
                        .init(color: Color("Indigo400").opacity(0), location: 0.0),
                        .init(color: Color("Indigo400").opacity(0.55), location: 0.32),
                        .init(color: Color("Indigo400").opacity(0.55), location: 0.68),
                        .init(color: Color("Indigo400").opacity(0), location: 1.0)
                    ],
                    startPoint: .leading, endPoint: .trailing
                )
                .mask(
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                )
                .frame(width: w, height: h * 0.48)
                .position(x: w / 2, y: h * 0.76)

                RoadShape()
                    .fill(Color("GameBlack"))
                    .frame(width: w * 0.22, height: h * 0.48)
                    .position(x: w / 2, y: h * 0.76)

                RoadEdgesShape()
                    .stroke(Color("Yellow500").opacity(0.85), lineWidth: 2)
                    .frame(width: w * 0.22, height: h * 0.48)
                    .position(x: w / 2, y: h * 0.76)

                RoadDashes()
                    .frame(width: w * 0.22, height: h * 0.48)
                    .position(x: w / 2, y: h * 0.76)

                if showsCar {
                    CarShape()
                        .frame(width: w * 0.1, height: w * 0.09)
                        .position(x: w / 2, y: h * 0.80)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

struct HillsShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.25))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY),
                       control: CGPoint(x: r.midX, y: r.minY + r.height * 0.45))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private struct RoadShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX - r.width * 0.06, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX + r.width * 0.06, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

private struct RoadEdgesShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX - r.width * 0.06, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.move(to: CGPoint(x: r.midX + r.width * 0.06, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        return p
    }
}

private struct RoadDashes: View {
    var body: some View {
        GeometryReader { geo in
            ForEach(0..<6, id: \.self) { k in
                let t = (CGFloat(k) + 0.5) / 6
                Capsule()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: 1.5 + 3.5 * t, height: 4 + 26 * t * t)
                    .position(x: geo.size.width / 2, y: geo.size.height * (0.08 + 0.9 * t * t))
            }
        }
    }
}

struct CarShape: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: h * 0.25)
                    .fill(Color("Indigo300"))
                    .frame(width: w * 0.62, height: h * 0.55)
                    .position(x: w / 2, y: h * 0.25)
                RoundedRectangle(cornerRadius: h * 0.3)
                    .fill(Color("Coral500"))
                    .frame(width: w, height: h * 0.62)
                    .position(x: w / 2, y: h * 0.62)
                Capsule().fill(Color("Yellow300"))
                    .frame(width: w * 0.16, height: h * 0.1)
                    .position(x: w * 0.2, y: h * 0.6)
                Capsule().fill(Color("Yellow300"))
                    .frame(width: w * 0.16, height: h * 0.1)
                    .position(x: w * 0.8, y: h * 0.6)
            }
        }
    }
}

#Preview {
    RoadSceneView().frame(height: 280).environment(\.layoutDirection, .rightToLeft)
}

enum TutorialLock {
    static func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}

struct TutorialHintPill: View {
    var shake: Int

    var body: some View {
        Text("شاهد الشرح")
            .font(SalisFont.caption.weight(.bold))
            .foregroundStyle(Color("Navy800"))
            .padding(.horizontal, SalisSpacing.sm)
            .padding(.vertical, SalisSpacing.xs)
            .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            .fixedSize()
            .keyframeAnimator(initialValue: CGFloat(0), trigger: shake) { content, x in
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
            .accessibilityHidden(true)
    }
}

struct CarTutorialView: View {
    var showsStartButton = false
    var onStart: () -> Void = {}
    var onClose: () -> Void = {}

    @State private var player: AVPlayer? = {
        let videoTypes: Set<String> = ["mp4", "mov", "m4v"]
        let all = Bundle.main.urls(forResourcesWithExtension: nil, subdirectory: nil) ?? []
        if let url = all.first(where: {
            $0.deletingPathExtension().lastPathComponent.lowercased() == "tutorial"
                && videoTypes.contains($0.pathExtension.lowercased())
        }) {
            return AVPlayer(url: url)
        }
        #if DEBUG
        print("Tutorial video not found. Files with this name:",
              all.map(\.lastPathComponent).filter { $0.lowercased().contains("tutorial") })
        #endif
        return nil
    }()

    @State private var isPlaying = false
    @State private var hintShake = 0
    @State private var hintBuzz = 0
    @State private var watchedSeconds = 0
    @AppStorage("salisCarTutorialWatchedDayOnce") private var watchedOnce = false
    private var canStart: Bool { watchedOnce || player == nil }

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: SalisSpacing.md) {
                VStack(spacing: SalisSpacing.md) {
                    header
                    ScrollView {
                        VStack(spacing: SalisSpacing.md) {
                            video
                            instructions
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                .padding(SalisSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color("Navy800"), in: RoundedRectangle(cornerRadius: SalisRadius.sheet))
                .overlay(
                    RoundedRectangle(cornerRadius: SalisRadius.sheet)
                        .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                )

                if showsStartButton {
                    Button(action: onStart) {
                        Text(SalisButtonLabel.start)
                            .font(SalisFont.button)
                            .foregroundStyle(Color("Navy800"))
                            .frame(maxWidth: .infinity)
                            .frame(height: SalisSize.primaryButtonHeight)
                            .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    }
                    .disabled(!canStart)
                    .opacity(canStart ? 1 : 0.4)
                }
            }
            .padding(.horizontal, SalisSpacing.screenMargin)
            .padding(.vertical, SalisSpacing.md)
        }
        .onAppear {
            Task.detached(priority: .userInitiated) {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playback, mode: .moviePlayback)
                try? session.setActive(true)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: hintBuzz)
        .task {
            guard showsStartButton else { return }
            try? await Task.sleep(for: .seconds(2))
            // أول استخدام فقط: يكرر التنبيه لين يشغّل المقطع
            // بعدها: اهتزاز واحد بس
            repeat {
                guard !Task.isCancelled, !isPlaying else { return }
                hintBuzz += 1
                hintShake += 1
                if canStart { return }
                try? await Task.sleep(for: .seconds(3))
            } while !Task.isCancelled && !canStart
        }
        .onDisappear { player?.pause() }
    }

    private var header: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
            Spacer()
            Text("شرح اللعبة")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .padding(.horizontal, SalisSpacing.md)
                .frame(minHeight: SalisSize.secondaryButtonHeight)
                .background(Color("Indigo500").opacity(0.5), in: Capsule())
        }
    }

    private var video: some View {
        Group {
            if let player {
                ZStack {
                    VideoPlayer(player: player)
                    if !isPlaying {
                        Button { player.play() } label: {
                            ZStack {
                                Circle().fill(Color.black.opacity(0.35)).frame(width: 84, height: 84)
                                Circle().fill(Color("Yellow500")).frame(width: 58, height: 58)
                                Image(systemName: "play.fill").foregroundStyle(Color("Navy800"))
                            }
                        }
                        .accessibilityLabel("تشغيل الفيديو")
                    }
                    if showsStartButton && !isPlaying {
                        TutorialHintPill(shake: hintShake)
                            .offset(y: -70)
                    }
                }
                .onReceive(player.publisher(for: \.timeControlStatus)) { status in
                    isPlaying = status != .paused
                }
                .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                    // يفتح الزر بعد ٢٠ ثانية مشاهدة فعلية
                    if player.timeControlStatus == .playing {
                        watchedSeconds += 1
                        if watchedSeconds >= 20 { watchedOnce = true }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { _ in
                    player.seek(to: .zero)
                    isPlaying = false
                    watchedOnce = true
                }
            } else {
                placeholder
            }
        }
        .aspectRatio(0.94, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: SalisRadius.button))
    }

    private var placeholder: some View {
        ZStack {
            RoadSceneView(showsCar: false)
            VStack {
                Spacer()
                CarShape().frame(width: 120, height: 104)
            }
            .padding(.bottom, SalisSpacing.xxxl)
            ZStack {
                Circle().fill(Color.black.opacity(0.35)).frame(width: 84, height: 84)
                Circle().fill(Color("Yellow500")).frame(width: 58, height: 58)
                Image(systemName: "play.fill").foregroundStyle(Color("Navy800"))
            }
        }
        .overlay(alignment: .topLeading) {
            HStack(spacing: SalisSpacing.xs) {
                Circle().fill(Color("Coral500")).frame(width: 8, height: 8)
                Text("الفيديو المسجّل").font(.system(.caption2))
            }
            .foregroundStyle(Color("Indigo50"))
            .padding(.horizontal, SalisSpacing.sm).padding(.vertical, SalisSpacing.xs)
            .background(Color("GameBlack").opacity(0.7), in: Capsule())
            .padding(SalisSpacing.sm)
        }
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text("التعليمات:")
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Yellow300"))
            Text("طريق الجُمل · إطالة الكلام")
                .font(SalisFont.secondary)
                .foregroundStyle(Color("Indigo50"))
            Text("يرجى اللعب في غرفة هادئة بعيدة عن الازعاج لضمان دقة التقاط الصوت، ويفضل ارتداء سماعات الرأس للحصول على أفضل تجربة لعب.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo100"))
            Text("السيارة تمشي لما تقول الكلمة كاملة. عند المطب خذ شهيق، ثم زفير هادي مسموع، وكمّل مباشرة بصوت هادي.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface").opacity(0.6), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }
}

#Preview {
    CarTutorialView(showsStartButton: true).environment(\.layoutDirection, .rightToLeft)
}

struct CarResultView: View {
    let viewModel: CarGameViewModel
    var onFeedback: () -> Void = {}
    var onPlayAgain: () -> Void = {}
    var onClose: () -> Void = {}

    @State private var filledStars = 0
    @State private var shownCount = 0

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: SalisSpacing.xl) {
                header
                Spacer(minLength: 0)
                starBadge
                VStack(spacing: SalisSpacing.xs) {
                    Text("أحسنت")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color("Indigo50"))
                    Text("واصل التدريب على الاستراتيجية.")
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo100"))
                }
                statsCard
                Spacer(minLength: 0)
                buttons
            }
            .padding(SalisSpacing.screenMargin)
        }
        .sensoryFeedback(.success, trigger: shownCount) { old, new in
            new > old
        }
        .task { await revealStars() }
    }

    private func revealStars() async {
        try? await Task.sleep(for: .milliseconds(150))
        let total = min(viewModel.points, viewModel.sentenceCount)
        guard total > 0 else { return }
        for index in 1...total {
            filledStars = index
            withAnimation(.easeOut(duration: 0.2)) { shownCount = index }
            try? await Task.sleep(for: .milliseconds(650))
        }
    }

    private func starSlot(_ index: Int, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        ZStack {
            Image(systemName: "star")
                .font(.system(size: size))
                .foregroundStyle(Color("Indigo300"))
            Image(systemName: "star.fill")
                .font(.system(size: size))
                .foregroundStyle(Color("Yellow500"))
                .scaleEffect(filledStars > index ? 1 : 0.2)
                .opacity(filledStars > index ? 1 : 0)
                .animation(.spring(duration: 0.5, bounce: 0.5), value: filledStars)
        }
        .offset(x: x, y: y)
    }

    private var header: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
            Spacer()
            Text("نتيجة التمرين")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
        }
    }

    private var starBadge: some View {
        ZStack {
            Circle().fill(Color("GlowBottom")).frame(width: 172, height: 172)
            Circle().stroke(Color("Indigo500"), lineWidth: SalisBorder.regular).frame(width: 148, height: 148)
            starSlot(0, size: 34, x: 96, y: -36)
            starSlot(1, size: 80, x: 0, y: 0)
            starSlot(2, size: 34, x: -96, y: -36)
            Circle().fill(Color("Indigo200")).frame(width: 6, height: 6).offset(x: -104, y: -78)
            Circle().fill(Color("Indigo50")).frame(width: 5, height: 5).offset(x: 104, y: -80)
            Circle().fill(Color("Coral500")).frame(width: 6, height: 6).offset(x: -112, y: 6)
            Circle().fill(Color("Indigo200")).frame(width: 6, height: 6).offset(x: 108, y: 20)
        }
        .frame(height: 190)
        .accessibilityHidden(true)
    }

    private var statsCard: some View {
        HStack {
            stat(value: "\(shownCount)/\(viewModel.sentenceCount)", label: "نجوم",
                 icon: "star.fill", tint: Color("Indigo50"), iconColor: Color("Yellow500"))
            Divider().overlay(Color("Indigo500"))
            stat(value: "\(viewModel.results.count)/\(viewModel.totalBumps)", label: "مطبّات عدّيتها",
                 icon: "checkmark", tint: Color("Coral500"), iconColor: Color("Coral500"))
        }
        .padding(SalisSpacing.cardPadding)
        .frame(height: 124)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }

    private func stat(value: String, label: LocalizedStringKey, icon: String,
                      tint: Color, iconColor: Color) -> some View {
        VStack(spacing: SalisSpacing.xxs) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(iconColor)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.16), in: Circle())
            Text(value)
                .font(SalisFont.title)
                .monospacedDigit()
                .foregroundStyle(Color("Indigo50"))
            Text(label)
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: SalisSpacing.sm) {
            Button(action: onFeedback) {
                Text("كيف كانت تجربتك؟")
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
            Button(action: onPlayAgain) {
                Text(SalisButtonLabel.playAgain)
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Indigo50"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: SalisRadius.button)
                            .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                    )
            }
        }
    }
}

#Preview {
    CarResultView(viewModel: CarGameViewModel())
        .environment(\.layoutDirection, .rightToLeft)
}

struct CarFeedbackView: View {
    var sentences: [GameSentence] = []
    var userRecordings: [String: URL] = [:]
    var onDone: () -> Void = {}

    @State private var player = ModelAudioPlayer()

    @State private var applied: [String: Bool] = [:]
    @State private var feeling: Feeling? = nil

    enum Feeling: CaseIterable {
        case easy, fine, hard

        var title: LocalizedStringKey {
            switch self {
            case .easy: return "مريح"
            case .fine: return "مناسب"
            case .hard: return "احتجت جهدًا"
            }
        }
    }

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(alignment: .leading, spacing: SalisSpacing.lg) {
                topArea
                    .padding(.horizontal, SalisSpacing.screenMargin)
                sheet
            }
        }
        .onDisappear { player.stop() }
    }

    private var topArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                // "تخطّى" first (on the right in Arabic), the game's name on the left
                Button("تخطّى", action: onDone)
                    .font(SalisFont.secondary)
                    .foregroundStyle(Color("Indigo50"))
                    .frame(minHeight: SalisSize.minTouchTarget)
                Spacer()
                Text("طريق الجُمل")
                    .font(SalisFont.secondary)
                    .foregroundStyle(Color("Indigo50"))
                    .padding(.horizontal, SalisSpacing.md)
                    .frame(minHeight: SalisSize.secondaryButtonHeight)
                    .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    .overlay(
                        RoundedRectangle(cornerRadius: SalisRadius.button)
                            .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                    )
            }
            Text("كيف كانت التجربة؟")
                .font(SalisFont.title)
                .foregroundStyle(Color("Indigo50"))
                .padding(.top, SalisSpacing.md)
            Text("ركّز على تطبيق الاستراتيجية، لا طلاقة الكلام.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
                .padding(.top, SalisSpacing.xs)
        }
    }

    private var sheet: some View {
        VStack(spacing: SalisSpacing.md) {
            ScrollView {
                VStack(spacing: SalisSpacing.md) {
                    if !triedSentences.isEmpty { compareCard }   // nothing recorded: no empty card
                    feelingCard
                }
            }
            .scrollIndicators(.hidden)

            Button(action: onDone) {
                Text(SalisButtonLabel.saveAndContinue)
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
        }
        .padding(SalisSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Color("Navy800")
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet,
                                                  topTrailingRadius: SalisRadius.sheet))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var compareCard: some View {
        card(title: "قارن تسجيلك بالنموذج", subtitle: "استمع للنموذج ثم لصوتك") {
            VStack(spacing: SalisSpacing.lg) {
                ForEach(triedSentences) { entry in
                    sentenceBlock(index: entry.index, item: entry.item)
                }
            }
        }
    }

    /// Only the sentences the player reached and recorded (with their place in the game,
    /// so "الجملة الثانية" stays the second one even if the first was skipped).
    private var triedSentences: [TriedSentence] {
        sentences.enumerated().compactMap { index, item in
            guard let url = userRecordings[item.id], FileManager.default.fileExists(atPath: url.path) else { return nil }
            return TriedSentence(index: index, item: item)
        }
    }

    private struct TriedSentence: Identifiable {
        let index: Int
        let item: GameSentence
        var id: String { item.id }
    }

    private static func ordinal(_ index: Int) -> String {
        let names = ["الأولى", "الثانية", "الثالثة"]
        return names.indices.contains(index) ? names[index] : "\(index + 1)"
    }

    @ViewBuilder
    private func sentenceBlock(index: Int, item: GameSentence) -> some View {
        let modelKey = "model_\(item.id)"
        let userKey = "user_\(item.id)"
        let userURL = userRecordings[item.id].flatMap {
            FileManager.default.fileExists(atPath: $0.path) ? $0 : nil
        }

        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text("الجملة \(Self.ordinal(index)):")
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Indigo200"))
            Text(item.phrases.joined(separator: " "))
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))

            audioRow(title: "تسجيل الأخصائي للاستراتيجية", buttonColor: Color("Coral500"),
                     playedColor: Color("Coral500"), restColor: Color("Indigo300"),
                     played: Int(player.progress(for: modelKey) * 20),
                     isEnabled: player.isAvailable(modelKey),
                     isPlaying: player.isPlaying(modelKey)) {
                player.toggle(resource: modelKey)
            }

            audioRow(title: "تسجيلك", buttonColor: Color("Indigo400"),
                     playedColor: Color("Indigo50"), restColor: Color("Indigo50"),
                     played: Int(player.progress(for: userKey) * 20),
                     isEnabled: userURL != nil,
                     isPlaying: player.isPlaying(userKey)) {
                if let userURL { player.toggle(key: userKey, url: userURL) }
            }

            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text("هل طبّقت الاستراتيجية؟")
                    .font(SalisFont.caption.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                Text("البدء السهل والتنفس الخفيف")
                    .font(SalisFont.caption)
                    .foregroundStyle(Color("Indigo200"))
            }
            .padding(.top, SalisSpacing.xs)

            HStack(spacing: SalisSpacing.sm) {
                choice("نعم", selected: applied[item.id] == true, showsCheck: true,
                       minHeight: SalisSize.secondaryButtonHeight) { applied[item.id] = true }
                choice("ليس بعد", selected: applied[item.id] == false, showsCheck: false,
                       minHeight: SalisSize.secondaryButtonHeight) { applied[item.id] = false }
            }
        }
    }

    private var feelingCard: some View {
        card(title: "كيف شعرت أثناء التمرين؟", subtitle: nil) {
            HStack(spacing: SalisSpacing.sm) {
                ForEach(Feeling.allCases, id: \.self) { f in
                    choice(f.title, selected: feeling == f, showsCheck: false) { feeling = f }
                }
            }
        }
    }

    private func card<Content: View>(title: LocalizedStringKey, subtitle: LocalizedStringKey?,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text(title)
                    .font(SalisFont.secondary.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                if let subtitle {
                    Text(subtitle)
                        .font(SalisFont.caption)
                        .foregroundStyle(Color("Indigo200"))
                }
            }
            content()
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
    }

    private func audioRow(title: LocalizedStringKey, buttonColor: Color,
                          playedColor: Color, restColor: Color, played: Int,
                          isEnabled: Bool, isPlaying: Bool,
                          action: @escaping () -> Void) -> some View {
        HStack(spacing: SalisSpacing.sm) {
            Text(title)
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 84, alignment: .leading)
            WaveformView(playedCount: played, playedColor: playedColor, restColor: restColor)
            Spacer(minLength: 0)
            Button(action: action) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: 48, height: 48)
                    .background(buttonColor, in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
            .disabled(!isEnabled)
        }
        .padding(SalisSpacing.xs)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
        .opacity(isEnabled ? 1 : 0.5)
    }

    private func choice(_ title: LocalizedStringKey, selected: Bool, showsCheck: Bool,
                        minHeight: CGFloat = SalisSize.primaryButtonHeight,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: SalisSpacing.xs) {
                if selected && showsCheck { Image(systemName: "checkmark") }
                Text(title)
            }
            .font(SalisFont.secondary.weight(selected ? .semibold : .regular))
            .foregroundStyle(Color("Indigo50"))
            .frame(maxWidth: .infinity)
            .frame(minHeight: minHeight)
            .background(selected ? Color("Indigo500") : Color("Navy800"),
                        in: RoundedRectangle(cornerRadius: SalisRadius.button))
            .overlay(
                RoundedRectangle(cornerRadius: SalisRadius.button)
                    .stroke(selected ? Color("Indigo300") : Color("Navy800"),
                            lineWidth: SalisBorder.selected)
            )
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct WaveformView: View {
    let playedCount: Int
    let playedColor: Color
    let restColor: Color

    private let heights: [CGFloat] = [0.3, 0.5, 0.4, 0.7, 0.9, 0.6, 1, 0.8, 0.5, 0.65,
                                      0.45, 0.3, 0.55, 0.75, 0.6, 0.4, 0.5, 0.35, 0.6, 0.45]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(heights.enumerated()), id: \.offset) { i, v in
                Capsule()
                    .fill(i < playedCount ? playedColor : restColor.opacity(0.7))
                    .frame(width: 3, height: max(4, 34 * v))
            }
        }
        .frame(height: 36)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

#Preview {
    CarFeedbackView().environment(\.layoutDirection, .rightToLeft)
}
