//
//  ProfileTopBar.swift
//  salis
//
//  الشريط العلوي في «حسابي»: زر الرجوع (يمين) والعنوان في النص.
//

import SwiftUI

struct ProfileTopBar: View {
    let onBack: () -> Void

    var body: some View {
        ZStack {
            Text("حسابي", comment: "عنوان صفحة الحساب (7-A)")
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button {
                    onBack()
                } label: {
                    // chevron.backward يتقلب مع RTL ويأشر لليمين
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SalisColors.indigo50)
                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                        .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                        .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("رجوع", comment: "زر الرجوع في صفحة الحساب"))

                Spacer()
            }
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .padding(.vertical, SalisSpacing.xs)
        // بدون خلفية — تبان خلفية الصفحة نفسها (طلب مها)
    }
}

#Preview {
    ProfileTopBar { }
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
