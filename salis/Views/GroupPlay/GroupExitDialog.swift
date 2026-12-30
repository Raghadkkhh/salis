//
//  GroupExitDialog.swift
//  salis
//
//  10-D / 11-C: "تبغى تطلع من الجولة؟" dialog for the group games.
//  Shown over the game with a dim background. Used by Taboo and Diwaniya.
//

import SwiftUI

extension EnvironmentValues {
    /// Set only for the room's host: closes the room for everyone.
    /// When set, the exit dialog shows a second way out: "أقفل الغرفة للكل".
    @Entry var closeRoomForAll: (() -> Void)? = nil
}

struct GroupExitDialog: View {
    @Environment(\.closeRoomForAll) private var closeRoomForAll

    var title = "تبغى تطلع من الجولة؟"
    var message = "لو طلعت الحين، الباقين بيكملون بدونك."
    /// The stay button. The Diwaniya says "كمّل" (it's a chat, not a game).
    var stayTitle = "كمّل اللعب"
    /// The second (text) button. nil: "بطلع" (or "بطلع بس…" for the host).
    var leaveTitle: String? = nil
    var systemImage = "rectangle.portrait.and.arrow.right"
    let onStay: () -> Void
    let onLeave: () -> Void

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()
                .onTapGesture(perform: onStay)
                .accessibilityHidden(true)

            VStack(spacing: GroupTheme.padding) {
                Image(systemName: systemImage)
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
                    Text(leaveTitle ?? (closeRoomForAll == nil ? "بطلع" : "بطلع بس، والباقين يكملون"))
                        .font(GroupTheme.body.weight(.semibold))
                        .foregroundStyle(GroupTheme.highlight)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.minTouchSize)
                }

                // Host only: end the room for everyone
                if let closeRoomForAll {
                    Button(action: closeRoomForAll) {
                        Text("أقفل الغرفة للكل")
                            .font(GroupTheme.body.weight(.semibold))
                            .foregroundStyle(GroupTheme.highlight)
                            .frame(maxWidth: .infinity)
                            .frame(height: GroupTheme.minTouchSize)
                    }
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

/// A one-button notice in the same style, e.g. "المضيف قفل الغرفة".
struct GroupNoticeDialog: View {
    var systemImage = "door.left.hand.closed"
    let title: String
    let message: String
    var buttonTitle = "تمام"
    let onDone: () -> Void

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()
                .onTapGesture(perform: onDone)
                .accessibilityHidden(true)

            VStack(spacing: GroupTheme.padding) {
                Image(systemName: systemImage)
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

                Button(action: onDone) {
                    Text(buttonTitle)
                        .font(GroupTheme.buttonFont)
                        .foregroundStyle(GroupTheme.buttonText)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.mainButtonHeight)
                        .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
                }
                .padding(.top, 8)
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

#Preview("المضيف قفل الغرفة") {
    ZStack {
        GroupBackground()
        GroupNoticeDialog(title: "المضيف قفل الغرفة",
                          message: "تقدر تسوي غرفة جديدة أو تدخل غرفة ثانية.",
                          onDone: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}

#Preview {
    ZStack {
        GroupBackground()
        GroupExitDialog(onStay: {}, onLeave: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
