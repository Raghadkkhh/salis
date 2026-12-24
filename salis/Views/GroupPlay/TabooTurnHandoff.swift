//
//  TabooTurnHandoff.swift
//  salis
//
//  Shown for 2 seconds on every phone when the turn passes to the next player.
//  The new explainer sees "دورك!", everyone else sees "الدور على <name>".
//

import SwiftUI

struct TabooTurnHandoff: View {
    let player: LobbyPlayer
    /// True on the phone of the player who explains next.
    let isMe: Bool

    @State private var appeared = false

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()

            VStack(spacing: SalisSpacing.md) {
                PlayerAvatar(avatar: player.avatar, size: 112)
                    .overlay(Circle().stroke(isMe ? GroupTheme.button : GroupTheme.indigoLight, lineWidth: 4))
                    .background(
                        Circle()
                            .fill(isMe ? GroupTheme.button.opacity(0.25) : GroupTheme.indigoLight.opacity(0.2))
                            .frame(width: 150, height: 150)
                            .scaleEffect(appeared ? 1 : 0.6)
                    )
                    .padding(.bottom, SalisSpacing.sm)

                Text(isMe ? "دورك! 🎤" : "الدور على \(player.name)")
                    .font(GroupTheme.largeTitle)
                    .foregroundStyle(isMe ? GroupTheme.button : GroupTheme.text)

                Text(isMe ? "استعد، بتشرح الحين" : "استعدوا تخمنون")
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.textSecondary)
            }
            .padding(.vertical, SalisSpacing.xl)
            .padding(.horizontal, SalisSpacing.xl)
            .frame(maxWidth: .infinity)
            .background(GroupTheme.modal, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(GroupTheme.border, lineWidth: 1))
            .padding(.horizontal, SalisSpacing.lg)
            .scaleEffect(appeared ? 1 : 0.85)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { appeared = true }
        }
        // Haptics (team rule): "دورك!" = .warning, only on the next explainer's phone
        .sensoryFeedback(.warning, trigger: appeared) { _, shown in shown && isMe }
        .accessibilityElement(children: .combine)
    }
}

#Preview("جوال هيا (دورها)") {
    TabooTurnHandoff(player: TabooGameView.samplePlayers(me: 4)[4], isMe: true)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

#Preview("جوال الباقين") {
    TabooTurnHandoff(player: TabooGameView.samplePlayers(me: 0)[4], isMe: false)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
