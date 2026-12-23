//
//  SocialSection.swift
//  salis
//
//  قسم «تطورك في التواصل مع الآخرين».
//  ⚠︎ الحالة بعد أول جلسة جماعية مو مرسومة للحين، فنعرض الحالة الفاضية دايم.
//  تنربط بعدين مع ألعاب لمياء الجماعية.
//

import SwiftUI

struct SocialSection: View {
    let sessionsCount: Int

    var body: some View {
        ProfileCardSection(
            icon: "person.2",
            title: LocalizedStringResource("تطورك في التواصل مع الآخرين", comment: "عنوان قسم الجلسات الجماعية")
        ) {
            VStack(spacing: SalisSpacing.xs) {
                Image(systemName: "person.2")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(SalisColors.indigo200)
                    .accessibilityHidden(true)
                Text("لسه ما لعبت مع الناس", comment: "عنوان الحالة الفاضية للجلسات الجماعية")
                    .font(SalisFont.button)
                    .foregroundStyle(SalisColors.indigo50)
                Text("بعد كل جلسة جماعية نسألك: هل حسيت إنك استفدت؟ وكم ثقتك؟ وتظهر نتيجتك هنا.",
                     comment: "شرح الحالة الفاضية للجلسات الجماعية")
                    .font(SalisFont.secondary)
                    .foregroundStyle(SalisColors.indigo200)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, SalisSpacing.xl)
            .padding(.horizontal, SalisSpacing.md)
            .frame(maxWidth: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous)
                    .strokeBorder(SalisColors.indigo200.opacity(0.3), lineWidth: SalisBorder.regular) // ⚠︎
            )
            .accessibilityElement(children: .combine)
        }
    }
}

#Preview {
    ScrollView {
        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
            SocialSection(sessionsCount: 0)
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
