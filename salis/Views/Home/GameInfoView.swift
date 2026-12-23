//
//  GameInfoView.swift
//  salis
//
//  تحت الكاروسيل: عنوان اللعبة + وصفها + الشرائح (Chips).
//  يتغير مع الكرت اللي في النص، بتلاشي خفيف (cross-fade).
//

import SwiftUI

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
    @Previewable @State var index = 2

    ZStack {
        HomeBackground()
        VStack(spacing: SalisSpacing.xl) {
            GameInfoView(game: Game.all[index])
                .animation(.easeInOut(duration: 0.2), value: index)
            Button("اللعبة التالية") { index = (index + 1) % Game.all.count }
                .tint(SalisColors.yellow500)
        }
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
