//
//  ProfileCardSection.swift
//  salis
//
//  الكرت المشترك لأقسام «رحلتي»: هيدر لاصق (أيقونة + عنوان + شي اختياري يسار) ومحتوى تحته.
//  الهيدر يلصق فوق وقت السكرول (Section داخل LazyVStack بـ pinnedViews).
//

import SwiftUI

/// الأرقام تطلع بالهندية (٠ ١ ٢) مثل التصميم
/// ⚠︎ التطبيق عربي بس للحين، فثبتنا اللغة. لو أضفنا لغة ثانية نشيلها ونخليها تتبع جهاز المستخدم.
enum ProfileNumber {
    static func text(_ value: Int) -> String {
        // "ar" لحالها صارت تطلع أرقام إنجليزية، فنحدد نظام الأرقام العربي صراحة
        value.formatted(.number.locale(Locale(identifier: "ar@numbers=arab")))
    }
}

struct ProfileCardSection<Content: View, Accessory: View>: View {
    let icon: String
    let title: LocalizedStringResource
    @ViewBuilder var accessory: () -> Accessory
    @ViewBuilder var content: () -> Content

    private let radius = SalisRadius.card

    var body: some View {
        Section {
            content()
                .padding(SalisSpacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
                        .fill(SalisColors.indigo50.opacity(0.07)) // ⚠︎ زجاج ٧٪
                )
                .overlay(
                    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
                        .strokeBorder(SalisColors.indigo50.opacity(0.12), lineWidth: SalisBorder.regular) // ⚠︎
                )
        } header: {
            header
        }
    }

    private var header: some View {
        HStack(spacing: SalisSpacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .accessibilityHidden(true)
            Text(title)
                .font(SalisFont.secondary.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
            accessory()
        }
        .foregroundStyle(SalisColors.indigo50.opacity(0.65)) // ⚠︎
        .padding(.horizontal, SalisSpacing.md)
        .frame(minHeight: SalisSize.iconButton) // ارتفاع 40
        .background(
            UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius, style: .continuous)
                .fill(SalisColors.glowTop.opacity(0.96)) // ⚠︎ التصميم #261F84
        )
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(SalisColors.indigo50.opacity(0.1))
                .frame(height: SalisBorder.regular)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension ProfileCardSection where Accessory == EmptyView {
    init(icon: String, title: LocalizedStringResource, @ViewBuilder content: @escaping () -> Content) {
        self.icon = icon
        self.title = title
        self.accessory = { EmptyView() }
        self.content = content
    }
}

#Preview {
    ScrollView {
        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
            ProfileCardSection(icon: "star", title: "عنوان القسم") {
                Text(verbatim: "المحتوى").foregroundStyle(SalisColors.indigo50)
            }
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
