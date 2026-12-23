//
//  StarsSection.swift
//  salis
//
//  قسم النجوم في «رحلتي»: الشارة الحالية + عدد النجوم + شريط التقدم + نجوم كل لعبة.
//

import SwiftUI

struct StarsSection: View {
    let progress: ProfileProgress

    var body: some View {
        ProfileCardSection(icon: "star", title: headerTitle) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: SalisSpacing.md) {
                    currentBadgeCircle
                    starsCount
                }

                StarsProgressBar(stars: progress.totalStars)
                    .padding(.top, SalisSpacing.lg)

                Text(nextBadgeText)
                    .font(SalisFont.button)
                    .foregroundStyle(SalisColors.indigo50)
                    .padding(.top, SalisSpacing.xs)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle()
                    .fill(SalisColors.indigo50.opacity(0.1))
                    .frame(height: SalisBorder.regular)
                    .padding(.vertical, SalisSpacing.md)

                detailsHeader
                    .padding(.bottom, SalisSpacing.sm)

                HStack(spacing: SalisSpacing.xs) {
                    GameStarsTile(
                        icon: "leaf",
                        title: LocalizedStringResource("لعبة الكلمات", comment: "اسم لعبة الكلمات في تفاصيل النجوم"),
                        stars: progress.wordsGameStars
                    )
                    GameStarsTile(
                        icon: "car",
                        title: LocalizedStringResource("لعبة الجمل", comment: "اسم لعبة الجمل في تفاصيل النجوم"),
                        stars: progress.sentencesGameStars
                    )
                }
            }
        }
    }

    // MARK: - أجزاء

    private var starsCount: some View {
        HStack(spacing: SalisSpacing.xs) {
            Image(systemName: "star.fill")
                .font(.system(size: 22))
                .foregroundStyle(SalisColors.yellow500)
                .accessibilityHidden(true)
            Text(verbatim: ProfileNumber.text(progress.totalStars))
                .font(SalisFont.largeTitle)
                .foregroundStyle(SalisColors.indigo50)
            Text("من \(ProfileNumber.text(ProfileProgress.maxStars)) نجمة",
                 comment: "بعد عدد النجوم: «من ٣٠ نجمة»")
                .font(SalisFont.subtitle)
                .foregroundStyle(SalisColors.indigo100)
        }
        .accessibilityElement(children: .combine)
    }

    private var detailsHeader: some View {
        HStack {
            Text("تفاصيل نجومك", comment: "عنوان تفاصيل النجوم لكل لعبة")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(SalisColors.indigo50)
            Spacer()
            Text("\(ProfileNumber.text(progress.totalStars)) نجمة", comment: "مجموع النجوم في تفاصيل النجوم")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo200)
        }
    }

    @ViewBuilder
    private var currentBadgeCircle: some View {
        let size: CGFloat = 64 // ⚠︎ ما له توكن
        if progress.earnedBadges.isEmpty {
            Circle()
                .strokeBorder(SalisColors.indigo200.opacity(0.5),
                              style: StrokeStyle(lineWidth: SalisBorder.selected, dash: [5, 4]))
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: "star.fill")
                        .font(.system(size: SalisIcon.regular))
                        .foregroundStyle(SalisColors.indigo200.opacity(0.4))
                }
                .accessibilityHidden(true)
        } else {
            // ⚠︎ شكل الشارة المكتسبة مو مرسوم في التصميم
            Circle()
                .fill(SalisColors.yellow500)
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: "star.fill")
                        .font(.system(size: SalisIcon.large))
                        .foregroundStyle(SalisColors.navy800)
                }
                .accessibilityHidden(true)
        }
    }

    // MARK: - النصوص

    private var headerTitle: LocalizedStringResource {
        if let last = progress.earnedBadges.last {
            // ⚠︎ نص الهيدر بعد أول شارة مو مرسوم
            return LocalizedStringResource("شارتك: \(String(localized: last.title))",
                                           comment: "هيدر قسم النجوم لما يكون عنده شارة")
        }
        return LocalizedStringResource("لا توجد شارة بعد", comment: "هيدر قسم النجوم قبل أول شارة")
    }

    private var nextBadgeText: LocalizedStringResource {
        guard let next = progress.nextBadge else {
            // ⚠︎ مو مرسوم
            return LocalizedStringResource("جمعت كل الشارات!", comment: "لما يجمع كل الشارات")
        }
        let remaining = ProfileNumber.text(next.requiredStars - progress.totalStars)
        let badge = String(localized: next.title)
        if next == .beginner {
            return LocalizedStringResource("اجمع \(remaining) نجوم لتحصل على أول شارة (\(badge))",
                                           comment: "كم نجمة باقية على أول شارة")
        }
        return LocalizedStringResource("اجمع \(remaining) نجوم لتحصل على شارة (\(badge))",
                                       comment: "كم نجمة باقية على الشارة الجاية")
    }
}

// MARK: - شريط التقدم (يتعبى من اليمين مع RTL)

struct StarsProgressBar: View {
    let stars: Int

    private var fraction: CGFloat {
        CGFloat(min(stars, ProfileProgress.maxStars)) / CGFloat(ProfileProgress.maxStars)
    }

    var body: some View {
        VStack(spacing: SalisSpacing.xs) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(SalisColors.glowBottom.opacity(0.6)) // ⚠︎
                    Capsule().fill(SalisColors.yellow500)
                        .frame(width: width * fraction)
                    // الفواصل عند ١٠ و ٢٠
                    tick.offset(x: width / 3 - 1)
                    tick.offset(x: width * 2 / 3 - 1)
                }
            }
            .frame(height: SalisSpacing.xs)

            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    label(10).position(x: width / 3, y: SalisSpacing.sm / 2)
                    label(20).position(x: width * 2 / 3, y: SalisSpacing.sm / 2)
                    label(30).position(x: width - SalisSpacing.xs, y: SalisSpacing.sm / 2)
                }
            }
            .frame(height: SalisSpacing.sm)
        }
        .accessibilityElement()
        .accessibilityLabel(Text("تقدم النجوم", comment: "شريط تقدم النجوم لـ VoiceOver"))
        .accessibilityValue(Text("\(ProfileNumber.text(stars)) من \(ProfileNumber.text(ProfileProgress.maxStars))",
                                 comment: "قيمة شريط تقدم النجوم"))
    }

    private var tick: some View {
        Rectangle()
            .fill(SalisColors.glowBottom.opacity(0.9)) // ⚠︎
            .frame(width: 2, height: SalisSpacing.md)
            .frame(height: SalisSpacing.xs)
    }

    private func label(_ value: Int) -> some View {
        Text(verbatim: ProfileNumber.text(value))
            .font(SalisFont.caption)
            .foregroundStyle(SalisColors.indigo200)
            .fixedSize()
    }
}

// MARK: - نجوم لعبة وحدة

struct GameStarsTile: View {
    let icon: String
    let title: LocalizedStringResource
    let stars: Int

    var body: some View {
        HStack(spacing: SalisSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(SalisColors.yellow500)
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(SalisColors.indigo50.opacity(0.08), // ⚠︎
                            in: RoundedRectangle(cornerRadius: SalisRadius.button, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text(title)
                    .font(SalisFont.secondary)
                    .foregroundStyle(SalisColors.indigo50)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(spacing: SalisSpacing.xxs) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(SalisColors.yellow500)
                        .accessibilityHidden(true)
                    Text(verbatim: ProfileNumber.text(stars))
                        .font(SalisFont.secondary.weight(.semibold))
                        .foregroundStyle(SalisColors.indigo50)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, SalisSpacing.sm)
        .frame(maxWidth: .infinity, minHeight: 64) // ⚠︎ ارتفاع 64
        .background(SalisColors.glowBottom.opacity(0.35), // ⚠︎
                    in: RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("فاضي وتجريبي") {
    ScrollView {
        LazyVStack(spacing: SalisSpacing.md, pinnedViews: [.sectionHeaders]) {
            StarsSection(progress: ProfileProgress())
            StarsSection(progress: SampleProfileProgress().currentProgress())
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
