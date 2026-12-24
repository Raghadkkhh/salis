//
//  CarGameScreens.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import AVKit
import SwiftUI

// MARK: - CarGameFlow

//
//  CarGameFlow.swift
//  Views: connects the 5 car-game screens and owns the view model
//

enum CarRoute: Hashable {
    case tutorial, game, result, feedback
}

struct CarGameFlow: View {
    // One view model for the whole flow, so the game and result screens share data
    @State private var viewModel = CarGameViewModel()
    @State private var path: [CarRoute] = []

    var onClose: (() -> Void)? = nil

    var body: some View {
        NavigationStack(path: $path) {
            CarGameIntroView(
                onStart: { path.append(.game) },
                onShowTutorial: { path.append(.tutorial) },
                onBack: onClose
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: CarRoute.self) { route in
                destination(for: route)
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationBarBackButtonHidden(true)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    @ViewBuilder
    private func destination(for route: CarRoute) -> some View {
        switch route {
        case .tutorial:
            CarTutorialView(onClose: { path.removeLast() })
        case .game:
            CarGameView(
                viewModel: viewModel,
                onFinished: { path.append(.result) },
                onExit: { path = [] }
            )
        case .result:
            CarResultView(
                viewModel: viewModel,
                onFeedback: { path.append(.feedback) },
                onPlayAgain: { path = [.game] },
                onClose: { path = [] }
            )
        case .feedback:
            CarFeedbackView(onDone: { path = [] })
        }
    }
}

#Preview {
    CarGameFlow()
}

// MARK: - CarGameIntroView

//
//  CarGameIntroView.swift
//  salis
//
//  Views: screen 1 - game intro
//

struct CarGameIntroView: View {

    // Buttons only report events; the flow decides where to go
    var onStart: () -> Void = {}
    var onShowTutorial: () -> Void = {}
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack(alignment: .bottom) {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: 0) {
                RoadSceneView()
                    .frame(height: 300)
                    .overlay(alignment: .topLeading) { backButton }
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            sheet
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    @ViewBuilder
    private var backButton: some View {
        if let onBack {
        Button(action: onBack) {
            Image(systemName: "chevron.right")   // points right = back in RTL
                .font(.system(size: SalisIcon.regular, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
        }
        .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
        .padding(.top, 60)
        .padding(.horizontal, SalisSpacing.screenMargin)
        .accessibilityLabel("رجوع")
        }
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xl) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                    Text("طريق الجُمل")
                        .font(SalisFont.largeTitle)
                        .foregroundStyle(Color("Indigo50"))
                    Text("\(CarGameIntroContent.sentencesCount) جُمل")
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo200"))
                }
                Spacer()
                tutorialButton
            }

            HStack(spacing: SalisSpacing.gutter) {
                ForEach(CarGameIntroContent.strategies) { StrategyCard(info: $0) }
            }

            VStack(alignment: .leading, spacing: SalisSpacing.md) {
                Text("كيف تلعب؟")
                    .font(SalisFont.subtitle)
                    .foregroundStyle(Color("Indigo50"))
                HStack(alignment: .top, spacing: SalisSpacing.gutter) {
                    ForEach(CarGameIntroContent.steps) { StepView(step: $0) }
                }
            }

            Spacer(minLength: 0)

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
        .padding(.bottom, SalisSpacing.md)
        .frame(maxWidth: .infinity)
        .frame(maxHeight: 590)
        .background(
            Color("Navy800")
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet,
                                                  topTrailingRadius: SalisRadius.sheet))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var tutorialButton: some View {
        Button(action: onShowTutorial) {
            Text("شرح اللعبة")
                .font(SalisFont.secondary)
                .foregroundStyle(Color("Indigo50"))
                .padding(.horizontal, SalisSpacing.md)
                .frame(minHeight: SalisSize.secondaryButtonHeight)
                .background(Color("Indigo500").opacity(0.5), in: Capsule())
        }
    }
}

private struct StrategyCard: View {
    let info: StrategyInfo

    var body: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Image(systemName: info.icon)
                .font(.system(size: SalisIcon.large, weight: .regular))
                .foregroundStyle(Color("Yellow500"))
            Text(info.title)
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
            Text(info.detail)
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface"),
                    in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .combine)
    }
}

private struct StepView: View {
    let step: HowToStep

    var body: some View {
        VStack(spacing: SalisSpacing.xs) {
            Text("\(step.number)")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 32, height: 32)
                .background(Color("Indigo400"), in: Circle())
            Text(step.title)
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .multilineTextAlignment(.center)
            Text(step.detail)
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("الخطوة \(step.number): \(String(localized: step.title)) \(String(localized: step.detail))"))
    }
}

#Preview {
    CarGameIntroView()
}

// MARK: - RoadSceneView

//
//  RoadSceneView.swift
//  salis
//
//  Views: static road scene (sky, sun, hills, road, car) used on the intro screen.
//

struct RoadSceneView: View {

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
                    .fill(Color("GlowTop"))
                    .frame(height: h * 0.55)
                    .position(x: w / 2, y: h * 0.725)

                RoadShape()
                    .fill(Color("GameBlack"))
                    .frame(width: w * 0.22, height: h * 0.48)
                    .position(x: w / 2, y: h * 0.76)

                CarShape()
                    .frame(width: w * 0.1, height: w * 0.09)
                    .position(x: w / 2, y: h * 0.80)
            }
        }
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

// Simple car: body, window, lights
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

// MARK: - CarTutorialView

//
//  CarTutorialView.swift
//  Views: screen 2 - game tutorial (video + instructions)
//

struct CarTutorialView: View {
    var onClose: () -> Void = {}

    // Looks for tutorial.mp4 in the app bundle; shows a placeholder until we add it
    @State private var player: AVPlayer? = {
        Bundle.main.url(forResource: "tutorial", withExtension: "mp4").map { AVPlayer(url: $0) }
    }()

    var body: some View {
        ZStack {
            Color("Navy800").ignoresSafeArea()

            VStack(spacing: SalisSpacing.md) {
                header
                videoCard
                instructionsCard
                Spacer(minLength: 0)
            }
            .padding(SalisSpacing.screenMargin)
        }
        .onDisappear { player?.pause() }
    }

    private var header: some View {
        HStack {
            Text("شرح اللعبة")
                .font(SalisFont.subtitle)
                .foregroundStyle(Color("Indigo50"))
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
        }
    }

    private var videoCard: some View {
        ZStack {
            if let player {
                VideoPlayer(player: player)
            } else {
                // Placeholder until tutorial.mp4 is added to the project
                Color("GlowBottom")
                VStack(spacing: SalisSpacing.xs) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color("Yellow500"))
                    Text("الفيديو قريبًا")
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo200"))
                }
            }
        }
        .frame(height: 240)
        .clipShape(RoundedRectangle(cornerRadius: SalisRadius.sheet))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.sheet)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }

    private var instructionsCard: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text("التعليمات:")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Yellow500"))
            Text("السيارة تمشي لما تقول الكلمة كاملة، وخذ وقتك. عند المطب قف، خذ نفس مسموع، وكمّل الجملة مباشرة بصوت هادي مربوط بالنفس.")
                .font(SalisFont.body)
                .foregroundStyle(Color("Indigo50"))
            Text("يفضّل مكان هادي، وتمسك الجوال قريب منك.")
                .font(SalisFont.secondary)
                .foregroundStyle(Color("Indigo200"))
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }
}

#Preview {
    CarTutorialView().environment(\.layoutDirection, .rightToLeft)
}

// MARK: - CarResultView

//
//  CarResultView.swift
//  Views: screen 4 - game result
//

struct CarResultView: View {
    let viewModel: CarGameViewModel
    var onFeedback: () -> Void = {}
    var onPlayAgain: () -> Void = {}
    var onClose: () -> Void = {}

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: SalisSpacing.lg) {
                header
                Spacer(minLength: 0)
                starBadge
                VStack(spacing: SalisSpacing.xs) {
                    Text("أحسنت")
                        .font(SalisFont.largeTitle)
                        .foregroundStyle(Color("Indigo50"))
                    Text("واصل التدريب على الاستراتيجية.")
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo200"))
                }
                statsCard
                Spacer(minLength: 0)
                buttons
            }
            .padding(SalisSpacing.screenMargin)
        }
    }

    private var header: some View {
        HStack {
            Text("نتيجة التمرين")
                .font(SalisFont.subtitle)
                .foregroundStyle(Color("Indigo50"))
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
        }
    }

    private var starBadge: some View {
        ZStack {
            Circle()
                .fill(Color("CardSurface"))
                .overlay(Circle().stroke(Color("Indigo500"), lineWidth: SalisBorder.regular))
            Image(systemName: "star.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color("Yellow500"))
        }
        .frame(width: 160, height: 160)
        .accessibilityHidden(true)
    }

    private var statsCard: some View {
        HStack {
            stat(value: "\(viewModel.sentenceCount)/\(viewModel.sentenceCount)",
                 label: "جُمل مكتملة", icon: "checkmark.circle")
            Divider().overlay(Color("Indigo500"))
            stat(value: "\(viewModel.points)", label: "نقطة ممارسة", icon: "star.fill")
        }
        .padding(SalisSpacing.cardPadding)
        .frame(height: 112)
        .background(Color("CardSurface"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }

    private func stat(value: String, label: LocalizedStringKey, icon: String) -> some View {
        VStack(spacing: SalisSpacing.xxs) {
            Image(systemName: icon)
                .foregroundStyle(Color("Yellow500"))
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
                            .stroke(Color("Indigo400"), lineWidth: SalisBorder.selected)
                    )
            }
        }
    }
}

#Preview {
    CarResultView(viewModel: CarGameViewModel())
        .environment(\.layoutDirection, .rightToLeft)
}

// MARK: - CarFeedbackView

//
//  CarFeedbackView.swift
//  Views: screen 5 - feedback after the game
//  TODO: add the "compare with model recording" card when recordings are ready,
//  and save the answers (SwiftData) instead of keeping them in @State.
//

struct CarFeedbackView: View {
    var onDone: () -> Void = {}

    @State private var appliedStrategy: Bool?
    @State private var feeling: Feeling?

    enum Feeling: CaseIterable {
        case hard, fine, easy

        var title: LocalizedStringKey {
            switch self {
            case .hard: return "احتجت جهد"
            case .fine: return "مناسب"
            case .easy: return "مريح"
            }
        }
    }

    var body: some View {
        ZStack {
            Color("Navy800").ignoresSafeArea()

            VStack(alignment: .leading, spacing: SalisSpacing.lg) {
                HStack {
                    Text("كيف كانت التجربة؟")
                        .font(SalisFont.title)
                        .foregroundStyle(Color("Indigo50"))
                    Spacer()
                    Button("تخطّى", action: onDone)
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo200"))
                        .frame(minHeight: SalisSize.minTouchTarget)
                }

                section(title: "هل طبّقت الاستراتيجية؟",
                        subtitle: "نفس هادي، وبداية صوت ناعمة مربوطة به") {
                    HStack(spacing: SalisSpacing.sm) {
                        choice("نعم", selected: appliedStrategy == true) { appliedStrategy = true }
                        choice("ليس بعد", selected: appliedStrategy == false) { appliedStrategy = false }
                    }
                }

                section(title: "كيف شعرت أثناء التمرين؟", subtitle: nil) {
                    HStack(spacing: SalisSpacing.sm) {
                        ForEach(Feeling.allCases, id: \.self) { f in
                            choice(f.title, selected: feeling == f) { feeling = f }
                        }
                    }
                }

                Spacer()

                Button(action: onDone) {
                    Text(SalisButtonLabel.saveAndContinue)
                        .font(SalisFont.button)
                        .foregroundStyle(Color("Navy800"))
                        .frame(maxWidth: .infinity)
                        .frame(height: SalisSize.primaryButtonHeight)
                        .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                }
            }
            .padding(SalisSpacing.screenMargin)
        }
    }

    private func section<Content: View>(title: LocalizedStringKey, subtitle: LocalizedStringKey?,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            Text(title)
                .font(SalisFont.subtitle)
                .foregroundStyle(Color("Indigo50"))
            if let subtitle {
                Text(subtitle)
                    .font(SalisFont.secondary)
                    .foregroundStyle(Color("Indigo200"))
            }
            content()
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
    }

    private func choice(_ title: LocalizedStringKey, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(SalisFont.secondary.weight(selected ? .semibold : .regular))
                .foregroundStyle(Color("Indigo50"))
                .frame(maxWidth: .infinity)
                .frame(minHeight: SalisSize.primaryButtonHeight)
                .background(selected ? Color("Indigo500") : Color("Navy800"),
                            in: RoundedRectangle(cornerRadius: SalisRadius.button))
                .overlay(
                    RoundedRectangle(cornerRadius: SalisRadius.button)
                        .stroke(selected ? Color("Indigo300") : Color("Indigo500"),
                                lineWidth: selected ? SalisBorder.selected : SalisBorder.regular)
                )
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    CarFeedbackView().environment(\.layoutDirection, .rightToLeft)
}
