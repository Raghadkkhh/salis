//
//  DailyActivity.swift
//  salis
//
//  الأيام اللي لعب فيها المستخدم — منها نحسب السلسلة (Streak) والتقدم الأسبوعي.
//  طبقة Model في MVVM.
//
//  - اليوم يبدأ برتقالي (حلقة)، ولما يخلّص لعبة ينحفظ تاريخه ويصير أصفر ✓ (مرة وحدة باليوم).
//  - الألعاب تنادي DailyActivity.recordPractice() لما تخلص اللعبة.
//  - الأيام قبل ما يبدأ تبقى فاضية: لو بدأ الثلاثاء، الأحد والاثنين فاضيين.
//  - السلسلة تنحسب بالتواريخ الحقيقية، فما تنقطع مع بداية أسبوع جديد.
//
//  ⚠︎ المفتاح "practiceDays" مشترك — لو احتاجته ألعاب البنات يقرونه من هنا.
//

import SwiftUI

enum DailyActivity {
    /// مفتاح الحفظ في UserDefaults — مصفوفة تواريخ بصيغة "2026-12-24"
    static let storageKey = "practiceDays"

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    /// التاريخ كنص ثابت (بدون وقت) عشان نقارن الأيام بسهولة
    static func key(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// كل الأيام اللي لعب فيها
    static func activeDays(in defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: storageKey) ?? [])
    }

    /// يسجّل إن المستخدم لعب اليوم (لو مسجّل من قبل ما يسوي شي).
    /// تناديه اللعبة لما يخلّصها المستخدم.
    static func recordPractice(on date: Date = .now, in defaults: UserDefaults = .standard) {
        var days = activeDays(in: defaults)
        guard days.insert(key(for: date)).inserted else { return }
        defaults.set(days.sorted(), forKey: storageKey)
    }

    /// عدد الأيام المتتالية لين اليوم.
    /// لو ما لعب اليوم للحين نعد من أمس، عشان السلسلة ما تنقطع قبل ما يخلص اليوم.
    static func streak(endingOn today: Date = .now, activeDays days: Set<String>) -> Int {
        var day = today
        if !days.contains(key(for: day)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while days.contains(key(for: day)) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// أيام الأسبوع اللي فيه التاريخ، بالترتيب.
    /// firstWeekday: 1 = يبدأ الأحد (الهوم)، 7 = يبدأ السبت (حسابي)
    static func week(containing date: Date, firstWeekday: Int) -> [Date] {
        let weekday = calendar.component(.weekday, from: date) // 1 = الأحد … 7 = السبت
        let daysSinceStart = (weekday - firstWeekday + 7) % 7
        guard let start = calendar.date(byAdding: .day, value: -daysSinceStart, to: calendar.startOfDay(for: date)) else {
            return []
        }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }
}

// MARK: - الهوم: التقدم الأسبوعي (يبدأ الأحد)

extension DayProgress {
    /// الأسبوع الحالي من الأيام المحفوظة: اللي لعب فيه أصفر ✓، واليوم (لو ما لعب) حلقة برتقالية، والباقي فاضي
    static func currentWeek(now: Date = .now, defaults: UserDefaults = .standard) -> [DayProgress] {
        let days = DailyActivity.activeDays(in: defaults)
        let todayKey = DailyActivity.key(for: now)
        let dates = DailyActivity.week(containing: now, firstWeekday: 1)

        return zip(Weekday.allCases, dates).map { weekday, date in
            let key = DailyActivity.key(for: date)
            let status: DayStatus = days.contains(key) ? .done : (key == todayKey ? .today : .notStarted)
            return DayProgress(day: weekday, status: status)
        }
    }
}

// MARK: - حسابي: السلسلة (يبدأ السبت)

/// مصدر بيانات «رحلتي» الحقيقي: السلسلة من الأيام المحفوظة.
/// النجوم صفر لين نربطها مع الألعاب.
struct ActivityProfileProgress: ProfileProgressProviding {
    var defaults: UserDefaults = .standard

    func currentProgress() -> ProfileProgress {
        let now = Date.now
        let days = DailyActivity.activeDays(in: defaults)
        let week = DailyActivity.week(containing: now, firstWeekday: 7)
        let played = week.enumerated()
            .filter { days.contains(DailyActivity.key(for: $0.element)) }
            .map(\.offset)

        return ProfileProgress(
            playedDays: Set(played),
            streakDays: DailyActivity.streak(endingOn: now, activeDays: days)
        )
    }
}
