//
//  GameCardView.swift
//  salis
//
//  كرت لعبة واحد في كاروسيل الهوم: خلفية متدرجة + رسمة اللعبة + Tag (فردية/جماعية).
//  شكل بس — الضغط والتنقل في GameCarousel و HomeViewModel.
//

import SwiftUI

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

// MARK: - Preview

#Preview {
    ScrollView(.horizontal) {
        HStack(spacing: SalisSpacing.md) {
            ForEach(Game.all) { game in
                GameCardView(game: game)
            }
        }
        .padding(SalisSpacing.screenMargin)
    }
    .frame(maxHeight: .infinity)
    .background(HomeBackground())
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
