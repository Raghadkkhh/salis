//
//  GroupExitDialog.swift
//  salis
//
//  10-D / 11-C: "تبغى تطلع من الجولة؟" dialog for the group games.
//  Shown over the game with a dim background. Used by Taboo and Diwaniya.
//

import SwiftUI

struct GroupExitDialog: View {
    var title = "تبغى تطلع من الجولة؟"
    var message = "لو طلعت الحين، الباقين بيكملون بدونك."
    /// The stay button. The Diwaniya says "كمّل" (it's a chat, not a game).
    var stayTitle = "كمّل اللعب"
    let onStay: () -> Void
    let onLeave: () -> Void

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()
                .onTapGesture(perform: onStay)
                .accessibilityHidden(true)

            VStack(spacing: GroupTheme.padding) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(GroupTheme.textHint)
                    .frame(width: 72, height: 72)
                    .background(GroupTheme.indigo.opacity(0.35), in: Circle())
                    .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text(title)
                        .font(GroupTheme.title.weight(.bold))
                        .foregroundStyle(GroupTheme.text)
                        .multilineTextAlignment(.center)
                    Text(message)
                        .font(GroupTheme.caption)
                        .foregroundStyle(GroupTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                Button(action: onStay) {
                    Text(stayTitle)
                        .font(GroupTheme.buttonFont)
                        .foregroundStyle(GroupTheme.buttonText)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.mainButtonHeight)
                        .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
                }
                .padding(.top, 8)

                Button(action: onLeave) {
                    Text("اطلع")
                        .font(GroupTheme.body.weight(.semibold))
                        .foregroundStyle(GroupTheme.highlight)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.minTouchSize)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 32)
            .padding(.bottom, GroupTheme.padding)
            .background(GroupTheme.card, in: .rect(cornerRadius: GroupTheme.radiusSheet))
            .overlay(
                RoundedRectangle(cornerRadius: GroupTheme.radiusSheet)
                    .strokeBorder(GroupTheme.border, lineWidth: GroupTheme.borderWidth)
            )
            .padding(.horizontal, GroupTheme.margin)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
        }
    }
}

#Preview {
    ZStack {
        GroupBackground()
        GroupExitDialog(onStay: {}, onLeave: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
