//
//  AboutDisclaimerCard.swift
//  salis
//
//  بطاقة التنبيه: سلس مساند، ولا يغني عن أخصائي التخاطب.
//

import SwiftUI

struct AboutDisclaimerCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: SalisSpacing.xs) {
            Image("disclaimer-shield")
                .resizable()
                .scaledToFit()
                .frame(width: SalisIcon.regular, height: SalisIcon.regular)
                .foregroundStyle(SalisColors.yellow500)

            Text("سلس تطبيق مساند للتدريب والتواصل، ولا يُغني عن التقييم أو العلاج مع أخصائي التخاطب.",
                 comment: "تنبيه في شيت عن سلس: التطبيق لا يغني عن الأخصائي")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.yellow100)
                .lineSpacing(SalisSpacing.xs)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(SalisSpacing.cardPadding)
        .background(SalisColors.yellow500.opacity(0.08), in: .rect(cornerRadius: SalisRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .strokeBorder(SalisColors.yellow500.opacity(0.35), lineWidth: SalisBorder.regular)
        }
        // تُقرأ كعنصر واحد
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    AboutDisclaimerCard()
        .padding(SalisSpacing.screenMargin)
        .background(SalisColors.navy700)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
