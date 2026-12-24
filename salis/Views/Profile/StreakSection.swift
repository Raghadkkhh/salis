//
//  StreakSection.swift
//  salis
//
//  قسم السلسلة في «رحلتي»: الأيام السبعة (السبت يمين) واليوم الحالي بحد أصفر متقطع.
//

import SwiftUI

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

#Preview {
    ScrollView {
        LazyVStack(spacing: SalisSpacing.md, pinnedViews: [.sectionHeaders]) {
            StreakSection(progress: ProfileProgress(), today: 4, streak: 0)
            StreakSection(progress: SampleProfileProgress().currentProgress(), today: 3, streak: 3)
        }
        .padding(SalisSpacing.screenMargin)
    }
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
