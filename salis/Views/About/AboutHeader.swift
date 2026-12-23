//
//  AboutHeader.swift
//  salis
//
//  رأس شيت «عن سلس»: لوقو سلس (يمين) ← العنوان ← زر الإغلاق ✕ (يسار).
//

import SwiftUI

struct AboutHeader: View {
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: SalisSpacing.sm) {
            // لوقو سلس — زخرفي هنا (العنوان جنبه يكفي)، فمخفي عن VoiceOver
            SalisLogo(size: 48)
                .accessibilityHidden(true)

            Text("عن سلس", comment: "عنوان شيت عن سلس")
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(SalisColors.indigo50)
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                    .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("إغلاق", comment: "زر إغلاق شيت عن سلس"))
        }
    }
}

#Preview {
    AboutHeader { }
        .padding(SalisSpacing.screenMargin)
        .background(SalisColors.navy700)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
