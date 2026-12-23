//
//  WeeklyProgressCard.swift
//  salis
//
//  كرت «مستوى التقدّم الأسبوعي»: ٧ دوائر للأيام، كل دائرة حالتها تم / اليوم / ما بدأ.
//  الـ View يعرض البيانات اللي تجيه من HomeViewModel (week) بس.
//

import SwiftUI

struct WeeklyProgressCard: View {
    let week: [DayProgress]

    /// مقاس دائرة اليوم في التصميم
    private let circleSize: CGFloat = 32

    var body: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            Text("مستوى التقدّم الأسبوعي", comment: "عنوان كرت التقدم الأسبوعي في الهوم")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(SalisColors.indigo200)
                .accessibilityAddTraits(.isHeader)

            // الأيام موزعة على كامل العرض (space-between). في RTL الأحد يطلع يمين
            HStack(spacing: 0) {
                ForEach(Array(week.enumerated()), id: \.element.id) { index, day in
                    dayView(day)
                    if index < week.count - 1 {
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(.vertical, SalisSpacing.md)
        .padding(.horizontal, SalisSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SalisColors.navy800, in: RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous)
                .strokeBorder(SalisColors.glowTop, lineWidth: SalisBorder.regular)
        )
        .padding(.horizontal, SalisSpacing.screenMargin)
    }

    // MARK: - يوم واحد

    private func dayView(_ day: DayProgress) -> some View {
        VStack(spacing: SalisSpacing.xxs) {
            dayCircle(day.status)
            Text(day.day.letter)
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(day.status == .today ? SalisColors.indigo50 : SalisColors.indigo200)
        }
        // VoiceOver يقرأ اليوم كامل: «الخميس، اليوم»
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("\(String(localized: day.day.name))، \(String(localized: day.status.accessibilityLabel))",
                 comment: "قراءة VoiceOver ليوم في التقدم الأسبوعي: اسم اليوم، الحالة")
        )
    }

    @ViewBuilder
    private func dayCircle(_ status: DayStatus) -> some View {
        switch status {
        case .done:
            // تم: أصفر وفيه ✓ كحلي
            Circle()
                .fill(SalisColors.yellow500)
                .frame(width: circleSize, height: circleSize)
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(SalisColors.navy800)
                )

        case .today:
            // اليوم: حلقة برتقالية وتعبئة برتقالية خفيفة ١٤٪
            Circle()
                .fill(SalisColors.coral500.opacity(0.14))
                .frame(width: circleSize, height: circleSize)
                .overlay(
                    Circle().strokeBorder(SalisColors.coral500, lineWidth: SalisBorder.selected)
                )

        case .notStarted:
            // ما بدأ: دائرة فاضية
            Circle()
                .fill(SalisColors.glowTop)
                .frame(width: circleSize, height: circleSize)
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack(alignment: .top) {
        HomeBackground()
        WeeklyProgressCard(week: DayProgress.sampleWeek)
            .padding(.top, 120)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
