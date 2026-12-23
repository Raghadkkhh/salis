//
//  GameCarousel.swift
//  salis
//
//  كاروسيل الألعاب + نقاط الصفحات.
//  - السحب (أكثر من 40 نقطة) ينقل للعبة التالية/السابقة.
//  - الضغط على كرت جانبي ينقله للنص، والضغط على اللي في النص يفتح اللعبة.
//  - RTL: أول لعبة على اليمين، والتالية على يسارها.
//  - Reduce Motion: التغيير يصير على طول بدون حركة.
//

import SwiftUI

struct GameCarousel: View {
    let viewModel: HomeViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// كم تحرك الإصبع وهو يسحب (يتصفر لما يخلص السحب)
    @State private var dragOffset: CGFloat = 0

    /// المسافة بين الكروت في التصميم = 16
    private let cardGap = SalisSpacing.md
    /// أقل سحب عشان ننتقل لكرت ثاني
    private let swipeThreshold: CGFloat = 40
    /// ارتفاع منطقة الكاروسيل في التصميم
    private let carouselHeight: CGFloat = 288

    private var step: CGFloat { GameCardView.size.width + cardGap }
    private var animation: Animation? { reduceMotion ? nil : .spring(duration: 0.4) }

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            PageDots(count: viewModel.games.count, selectedIndex: viewModel.selectedIndex)
            cards
        }
    }

    // MARK: - الكروت

    private var cards: some View {
        ZStack {
            ForEach(Array(viewModel.games.enumerated()), id: \.element.id) { index, game in
                card(game, at: index)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: carouselHeight)
        // الإزاحات (يمين/يسار) نحسبها بنفسنا، فنثبت الاتجاه هنا عشان ما تنقلب
        .environment(\.layoutDirection, .leftToRight)
        .contentShape(Rectangle())
        .simultaneousGesture(swipe)
        .animation(animation, value: viewModel.selectedIndex)
    }

    private func card(_ game: Game, at index: Int) -> some View {
        let isCenter = viewModel.isSelected(index)
        // كل ما زاد الرقم راح الكرت يسار (RTL)
        let distance = CGFloat(index - viewModel.selectedIndex)
        let x = -distance * step + dragOffset

        return Button {
            withAnimation(animation) {
                viewModel.cardTapped(at: index)
            }
        } label: {
            GameCardView(game: game)
                // داخل الكرت نرجع RTL عشان الـ Tag يطلع يمين
                .environment(\.layoutDirection, .rightToLeft)
        }
        .buttonStyle(.plain)
        .scaleEffect(isCenter ? 1 : 0.86)
        .opacity(isCenter ? 1 : 0.55)
        .offset(x: x)
        .zIndex(isCenter ? 1 : 0)
        // ♿ كل كرت زر باسم لعبته، واللي في النص «محدد»
        .accessibilityLabel(Text(game.title))
        .accessibilityAddTraits(isCenter ? .isSelected : [])
        .accessibilityHint(isCenter
            ? Text("يفتح اللعبة", comment: "تلميح VoiceOver للكرت اللي في النص")
            : Text("ينقلها للنص", comment: "تلميح VoiceOver للكرت الجانبي"))
    }

    // MARK: - السحب

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                // نتجاهل السحب العمودي (عشان ما يتعارض مع سكرول الصفحة)
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                dragOffset = value.translation.width
            }
            .onEnded { value in
                withAnimation(animation) {
                    // السحب يمين يجيب الكرت اللي على اليسار = اللعبة التالية
                    if value.translation.width > swipeThreshold {
                        viewModel.selectNext()
                    } else if value.translation.width < -swipeThreshold {
                        viewModel.selectPrevious()
                    }
                    dragOffset = 0
                }
            }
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
