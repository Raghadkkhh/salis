//
//  ProfileCardSection.swift
//  salis
//
//  الكرت المشترك لأقسام «رحلتي»: هيدر (أيقونة + عنوان + شي اختياري يسار) ومحتوى تحته.
//  الهيدر يمشي مع الكارد وقت السكرول (سكرول عادي، ما يلصق فوق).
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

// MARK: - قسم السلسلة

struct StreakSection: View {
    let progress: ProfileProgress
    let today: Int
    let streak: Int

    var body: some View {
        ProfileCardSection(icon: "flame", title: headerTitle) {
            VStack(alignment: .leading, spacing: SalisSpacing.md) {
                Text(bodyText)
                    .font(SalisFont.secondary)
                    .foregroundStyle(SalisColors.indigo100)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 0) {
                    ForEach(ProfileWeekday.allCases) { day in
                        dayView(day)
                        if day != .friday { Spacer(minLength: 0) }
                    }
                }
            }
        }
    }

    private var headerTitle: LocalizedStringResource {
        if streak == 0 {
            return LocalizedStringResource("ابدأ سلسلتك اليوم", comment: "هيدر السلسلة قبل ما يبدأ")
        }
        // ⚠︎ مو مرسوم في التصميم
        return LocalizedStringResource("سلسلتك: \(ProfileNumber.text(streak)) أيام",
                                       comment: "هيدر السلسلة: عدد الأيام المتتالية")
    }

    private var bodyText: LocalizedStringResource {
        if streak == 0 {
            return LocalizedStringResource("العب لعبة واحدة على الأقل لتبدأ السلسلة", comment: "شرح كيف تبدأ السلسلة")
        }
        // ⚠︎ مو مرسوم في التصميم
        return LocalizedStringResource("العب كل يوم عشان تحافظ على سلسلتك", comment: "تشجيع على الاستمرار في السلسلة")
    }

    private func dayView(_ day: ProfileWeekday) -> some View {
        let played = progress.playedDays.contains(day.rawValue)
        let isToday = day.rawValue == today

        return VStack(spacing: SalisSpacing.xxs) {
            ZStack {
                if played {
                    // ⚠︎ شكل اليوم اللي لعب فيه مو مرسوم
                    Circle().fill(SalisColors.yellow500)
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(SalisColors.navy800)
                } else if isToday {
                    Circle().strokeBorder(SalisColors.yellow500,
                                          style: StrokeStyle(lineWidth: SalisBorder.selected, dash: [4, 3]))
                } else {
                    Circle().fill(SalisColors.glowBottom.opacity(0.45)) // ⚠︎
                }
            }
            .frame(width: SalisSpacing.xxl, height: SalisSpacing.xxl)

            Text(day.letter)
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(SalisColors.indigo200)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day.name))
        .accessibilityValue(played
            ? Text("لعبت", comment: "حالة اليوم في السلسلة: لعب فيه")
            : (isToday
               ? Text("اليوم", comment: "حالة اليوم في السلسلة: هو اليوم الحالي")
               : Text("ما لعبت", comment: "حالة اليوم في السلسلة: ما لعب فيه")))
    }
}

// MARK: - قسم الشارات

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

// MARK: - قسم التواصل: نتيجة تقييم الجلسات الجماعية (قول بس لا تقول + الديوانية)
// (ربطته لمياء مع الألعاب الجماعية: يقرا من GroupSessionStore عن طريق ProfileProgress)

struct SocialSection: View {
    let sessionsCount: Int
    var averageBenefit: Double? = nil
    var averageConfidence: Double? = nil

    var body: some View {
        ProfileCardSection(
            icon: "person.2",
            title: LocalizedStringResource("تطورك في التواصل مع الآخرين", comment: "عنوان قسم الجلسات الجماعية")
        ) {
            if sessionsCount > 0 {
                results
            } else {
                emptyState
            }
        }
    }

    // MARK: بعد أول جلسة: عدد الجلسات + متوسط الاستفادة والثقة

    private var results: some View {
        HStack(spacing: SalisSpacing.xs) {
            statTile(icon: "person.2.fill",
                     value: Self.arabic(String(sessionsCount)),
                     label: sessionsCount == 1 ? "جلسة" : "جلسات")
            statTile(icon: "lightbulb.fill",
                     value: Self.outOfFive(averageBenefit),
                     label: "الاستفادة")
            statTile(icon: "heart.fill",
                     value: Self.outOfFive(averageConfidence),
                     label: "الثقة")
        }
    }

    private func statTile(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(SalisColors.yellow500)
                .accessibilityHidden(true)
            Text(verbatim: value)
                .font(SalisFont.subtitle)
                .foregroundStyle(SalisColors.indigo50)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
            Text(verbatim: label)
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo200)
        }
        .padding(.vertical, SalisSpacing.md)
        .frame(maxWidth: .infinity)
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous)
                .strokeBorder(SalisColors.indigo200.opacity(0.3), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .combine)
    }

    /// «٤٫٥ من ٥»، أو «—» قبل أي تقييم
    private static func outOfFive(_ value: Double?) -> String {
        guard let value else { return "—" }
        let rounded = (value * 10).rounded() / 10
        let text = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
        return "\(arabic(text)) من ٥"
    }

    /// أرقام عربية: 4.5 ← ٤٫٥
    private static func arabic(_ text: String) -> String {
        let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(text.map { ch in
            if let v = ch.wholeNumberValue { return digits[v] }
            return ch == "." ? "٫" : ch
        })
    }

    // MARK: قبل أول جلسة (نفس الشكل الأصلي)

    private var emptyState: some View {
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

#Preview("بعد ٣ جلسات") {
    ScrollView {
        SocialSection(sessionsCount: 3, averageBenefit: 4.3, averageConfidence: 3.5)
            .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
}

#Preview {
    ScrollView {
        LazyVStack(spacing: 0) {
            ProfileCardSection(icon: "star", title: "عنوان القسم") {
                Text(verbatim: "المحتوى").foregroundStyle(SalisColors.indigo50)
            }
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    
}
