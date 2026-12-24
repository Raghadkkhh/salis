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
        .buttonStyle(.plain)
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
        // ♿ النقاط تكرار لاختيار الكرت، فنخلي VoiceOver يقرأها جملة وحدة
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("اللعبة \(selectedIndex + 1) من \(count)",
                                 comment: "VoiceOver لنقاط الكاروسيل: رقم اللعبة الحالية من العدد الكلي"))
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
    .preferredColorScheme(.dark)
}
