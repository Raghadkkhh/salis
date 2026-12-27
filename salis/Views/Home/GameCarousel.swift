//
//  GameCarousel.swift
//  salis
//
//  كاروسيل الألعاب + نقاط الصفحات.
//  - سكرول أفقي حق iOS: الكروت تمشي مع الإصبع وتوقف على أقرب كرت.
//  - الضغط على كرت جانبي ينقله للنص، والضغط على اللي في النص يفتح اللعبة.
//  - RTL: أول لعبة على اليمين، والتالية على يسارها.
//  - Reduce Motion: التغيير يصير على طول بدون حركة.
//

import SwiftUI

struct GameCarousel: View {
    let viewModel: HomeViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// الكرت اللي واقف في النص حالياً (يتحدث والإصبع يسحب)
    @State private var scrolledIndex: Int?

    /// المسافة بين الكروت في التصميم = 16
    private let cardGap = SalisSpacing.md
    /// ارتفاع منطقة الكاروسيل في التصميم
    private let carouselHeight: CGFloat = 288

    private var animation: Animation? { reduceMotion ? nil : .spring(duration: 0.4) }

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            PageDots(count: viewModel.games.count, selectedIndex: viewModel.selectedIndex)
            cards
        }
    }

    // MARK: - الكروت (سكرول أفقي حق iOS: يمشي مع الإصبع ويوقف على كرت)

    private var cards: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                LazyHStack(spacing: cardGap) {
                    ForEach(Array(viewModel.games.enumerated()), id: \.element.id) { index, game in
                        card(game, at: index)
                            .id(index)
                    }
                }
                .scrollTargetLayout()
            }
            // هامش يخلي أول وآخر كرت يقدرون يوقفون في النص
            .contentMargins(.horizontal, (geo.size.width - GameCardView.size.width) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $scrolledIndex, anchor: .center)
            .scrollIndicators(.hidden)
            // الكروت الجانبية تبان برّا حدود السكرول
            .scrollClipDisabled()
        }
        .frame(height: carouselHeight)
        .onAppear { scrolledIndex = viewModel.selectedIndex }
        // الإصبع وقّف على كرت → نبلّغ الـ ViewModel
        .onChange(of: scrolledIndex) { _, newValue in
            if let newValue, newValue != viewModel.selectedIndex {
                viewModel.select(newValue)
            }
        }
        // الـ ViewModel غيّر الاختيار (مثلاً ضغط على كرت جانبي) → نحرك السكرول
        .onChange(of: viewModel.selectedIndex) { _, newValue in
            guard scrolledIndex != newValue else { return }
            withAnimation(animation) { scrolledIndex = newValue }
        }
    }

    private func card(_ game: Game, at index: Int) -> some View {
        let isCenter = viewModel.isSelected(index)

        return Button {
            withAnimation(animation) {
                viewModel.cardTapped(at: index)
            }
        } label: {
            GameCardView(game: game)
        }
        .buttonStyle(GroupTapStyle())
        // الكرت يكبر ويوضح وهو يقرب من النص، ويصغر ويبهت وهو يبعد — مع الإصبع
        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
            content
                .scaleEffect(phase.isIdentity ? 1 : 0.86)
                .opacity(phase.isIdentity ? 1 : 0.55)
        }
        // ♿ كل كرت زر باسم لعبته، واللي في النص «محدد»
        .accessibilityLabel(Text(game.title))
        .accessibilityAddTraits(isCenter ? .isSelected : [])
        .accessibilityHint(isCenter
            ? Text("يفتح اللعبة", comment: "تلميح VoiceOver للكرت اللي في النص")
            : Text("ينقلها للنص", comment: "تلميح VoiceOver للكرت الجانبي"))
    }
}

// MARK: - نقاط الصفحات

private struct PageDots: View {
    let count: Int
    let selectedIndex: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // في RTL أول نقطة يمين
        HStack(spacing: SalisSpacing.xs) {
            ForEach(0..<count, id: \.self) { index in
                let isActive = index == selectedIndex
                Capsule()
                    .fill(isActive ? SalisColors.yellow500 : SalisColors.glowTop)
                    .frame(width: isActive ? 24 : 8, height: 8)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: selectedIndex)
        // ♿ منطقة VoiceOver ارتفاعها 44 (النقاط 8 بس، وكانت تطلع «Hit area is too small» في الفحص).
        // الحشوة تنلغى بعدها عشان مكان النقاط في الشاشة ما يتغير.
        .padding(.vertical, 18)
        .contentShape(Rectangle())
        // ♿ النقاط تكرار لاختيار الكرت، فنخلي VoiceOver يقرأها جملة وحدة
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("اللعبة \(selectedIndex + 1) من \(count)",
                                 comment: "VoiceOver لنقاط الكاروسيل: رقم اللعبة الحالية من العدد الكلي"))
        .padding(.vertical, -18)
    }
}

// MARK: - كرت اللعبة

struct GameCardView: View {
    let game: Game

    /// مقاس الكرت في التصميم
    static let size = CGSize(width: 236, height: 280)
    /// زاوية الكرت في التصميم (28)
    private let cornerRadius: CGFloat = 28

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        ZStack(alignment: .topLeading) {
            background

            // الرسمة تعبّي الكرت كامل
            Image(game.kind.illustrationName)
                .resizable()
                .scaledToFill()
                .frame(width: Self.size.width, height: Self.size.height)
                .accessibilityHidden(true)

            // الـ Tag فوق يمين (leading في RTL)، ١٦ من الأطراف
            tag
                .padding(SalisSpacing.md)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(SalisColors.indigo200.opacity(0.3), lineWidth: SalisBorder.regular)
        )
    }

    // MARK: - الخلفية

    @ViewBuilder
    private var background: some View {
        switch game.kind {
        case .taboo:
            // تدرج 170° : indigo500 ← navy700
            LinearGradient(
                colors: [SalisColors.indigo500, SalisColors.navy700],
                startPoint: UnitPoint(x: 0.59, y: 0),
                endPoint: UnitPoint(x: 0.41, y: 1)
            )
        case .plane, .road, .fire:
            // عمودي: glowBottom ← أسود ← glowBottom (مثل التصميم 5-A النهائي)
            LinearGradient(
                colors: [SalisColors.glowBottom, SalisColors.black, SalisColors.glowBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Tag فردية / جماعية

    private var tag: some View {
        Text(game.mode.label)
            .font(SalisFont.secondary.weight(.semibold))
            .foregroundStyle(SalisColors.indigo50)
            .padding(.horizontal, SalisSpacing.sm)
            .frame(height: 28)
            // الستايل قايد: خلفية فاتحة شفافة (٨٪) + حد indigo200 بـ ٣٠٪
            .background(SalisColors.indigo50.opacity(0.08), in: Capsule())
            .overlay(Capsule().strokeBorder(SalisColors.indigo200.opacity(0.3), lineWidth: SalisBorder.regular))
    }
}

// MARK: - معلومات اللعبة تحت الكاروسيل

struct GameInfoView: View {
    let game: Game

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            VStack(spacing: SalisSpacing.xxs) {
                Text(game.title)
                    .font(SalisFont.title)
                    .foregroundStyle(SalisColors.indigo50)

                Text(game.description)
                    .font(SalisFont.body)
                    .foregroundStyle(SalisColors.indigo100)
            }
            .multilineTextAlignment(.center)

            chips
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .frame(maxWidth: .infinity)
        // لما تتغير اللعبة يتلاشى القديم ويطلع الجديد
        .id(game.kind)
        .transition(.opacity)
    }

    private var chips: some View {
        HStack(spacing: SalisSpacing.xs) {
            ForEach(Array(game.chips.enumerated()), id: \.offset) { _, chip in
                Text(chip)
                    .font(SalisFont.secondary.weight(.semibold))
                    .foregroundStyle(SalisColors.indigo50)
                    .padding(.horizontal, SalisSpacing.md)
                    .frame(minHeight: 32)
                    .background(SalisColors.glowBottom.opacity(0.5), in: Capsule())
                    .overlay(
                        Capsule().strokeBorder(SalisColors.indigo200.opacity(0.35), lineWidth: SalisBorder.regular)
                    )
            }
        }
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var viewModel = HomeViewModel()

    ZStack {
        HomeBackground()
        GameCarousel(viewModel: viewModel)
    }
    .environment(\.layoutDirection, .rightToLeft)
    
}
