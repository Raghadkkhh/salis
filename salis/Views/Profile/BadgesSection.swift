//
//  BadgesSection.swift
//  salis
//
//  قسم الشارات في «رحلتي»: مبتدئ (١٠) · متوسط (٢٠) · خبير (٣٠).
//

import SwiftUI

struct BadgesSection: View {
    let progress: ProfileProgress

    var body: some View {
        ProfileCardSection(
            icon: "medal",
            title: LocalizedStringResource("الشارات", comment: "عنوان قسم الشارات"),
            accessory: {
                Text("\(ProfileNumber.text(progress.earnedBadges.count)) من \(ProfileNumber.text(ProfileBadge.allCases.count))",
                     comment: "عدد الشارات المكتسبة من المجموع")
                    .font(SalisFont.caption)
                    .foregroundStyle(SalisColors.indigo200)
            },
            content: {
                HStack(spacing: SalisSpacing.xs) {
                    ForEach(ProfileBadge.allCases) { badge in
                        BadgeTile(badge: badge, earned: progress.isEarned(badge))
                    }
                }
            }
        )
    }
}

struct BadgeTile: View {
    let badge: ProfileBadge
    let earned: Bool

    var body: some View {
        VStack(spacing: SalisSpacing.xs) {
            ZStack {
                if earned {
                    // ⚠︎ شكل الشارة المفتوحة مو مرسوم في التصميم
                    Circle().fill(SalisColors.yellow500)
                    Image(systemName: "star.fill")
                        .font(.system(size: SalisIcon.regular))
                        .foregroundStyle(SalisColors.navy800)
                } else {
                    Circle().strokeBorder(SalisColors.indigo200.opacity(0.5), // ⚠︎
                                          style: StrokeStyle(lineWidth: SalisBorder.selected, dash: [5, 4]))
                    Image(systemName: "lock")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SalisColors.indigo200)
                }
            }
            .frame(width: 56, height: 56) // ⚠︎
            .accessibilityHidden(true)

            Text(badge.title)
                .font(SalisFont.button)
                .foregroundStyle(SalisColors.indigo50)
            Text("\(ProfileNumber.text(badge.requiredStars)) نجمة", comment: "كم نجمة تحتاج الشارة")
                .font(SalisFont.caption)
                .foregroundStyle(SalisColors.indigo200)
        }
        .padding(.vertical, SalisSpacing.md)
        .padding(.horizontal, SalisSpacing.xs)
        .frame(maxWidth: .infinity)
        .background(SalisColors.glowBottom.opacity(0.35), // ⚠︎
                    in: RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityValue(earned
            ? Text("مكتسبة", comment: "حالة الشارة: مكتسبة")
            : Text("مقفلة", comment: "حالة الشارة: مقفلة"))
    }
}

#Preview {
    ScrollView {
        LazyVStack(spacing: SalisSpacing.md, pinnedViews: [.sectionHeaders]) {
            BadgesSection(progress: ProfileProgress())
            BadgesSection(progress: ProfileProgress(wordsGameStars: 12, sentencesGameStars: 10))
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
