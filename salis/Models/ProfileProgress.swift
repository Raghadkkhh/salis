//
//  ProfileProgress.swift
//  salis
//
//  بيانات «رحلتي» في صفحة حسابي: النجوم، السلسلة، الشارات، الجلسات الجماعية.
//  طبقة Model في MVVM — مستقلة عن ملفات الألعاب.
//
//  الربط مع الألعاب (بعدين): نسوي struct يطبّق ProfileProgressProviding
//  ويقرا من الألعاب، ونمرره لـ ProfileViewModel. ما نعدل شي ثاني.
//

import SwiftUI

struct ProfileProgress: Equatable {
    /// نجوم «لعبة الكلمات»
    var wordsGameStars = 0
    /// نجوم «لعبة الجمل»
    var sentencesGameStars = 0
    /// الأيام اللي دخل فيها هالأسبوع: 0 = السبت … 6 = الجمعة
    var playedDays: Set<Int> = []
    /// كم يوم لعب هالأسبوع (تبدأ من جديد كل سبت)
    var streakDays = 0
    /// عدد الجلسات الجماعية اللي جاوب بعدها على أسئلة التقييم
    var groupSessionsCount = 0
    /// متوسط «الاستفادة» من ١ إلى ٥ (nil قبل أول جلسة)
    var groupAverageBenefit: Double? = nil
    /// متوسط «الثقة» من ١ إلى ٥ (nil قبل أول جلسة)
    var groupAverageConfidence: Double? = nil

    static let maxStars = 30

    var totalStars: Int { min(wordsGameStars + sentencesGameStars, Self.maxStars) }

    var earnedBadges: [ProfileBadge] {
        ProfileBadge.allCases.filter { totalStars >= $0.requiredStars }
    }

    var nextBadge: ProfileBadge? {
        ProfileBadge.allCases.first { totalStars < $0.requiredStars }
    }

    func isEarned(_ badge: ProfileBadge) -> Bool {
        totalStars >= badge.requiredStars
    }
}

// MARK: - الشارات

enum ProfileBadge: Int, CaseIterable, Identifiable {
    case beginner, intermediate, expert

    var id: Int { rawValue }

    var requiredStars: Int {
        switch self {
        case .beginner: 10
        case .intermediate: 20
        case .expert: 30
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .beginner: LocalizedStringResource("مبتدئ", comment: "اسم الشارة الأولى (١٠ نجوم)")
        case .intermediate: LocalizedStringResource("متوسط", comment: "اسم الشارة الثانية (٢٠ نجمة)")
        case .expert: LocalizedStringResource("خبير", comment: "اسم الشارة الثالثة (٣٠ نجمة)")
        }
    }
}

// MARK: - الأيام (السبت أول، مثل تصميم 7-A)

enum ProfileWeekday: Int, CaseIterable, Identifiable {
    case saturday, sunday, monday, tuesday, wednesday, thursday, friday

    var id: Int { rawValue }

    /// ترتيب اليوم الحالي (0 = السبت)
    static func todayIndex(calendar: Calendar = Calendar(identifier: .gregorian), now: Date = .now) -> Int {
        // weekday في التقويم: 1 = الأحد … 7 = السبت
        calendar.component(.weekday, from: now) % 7
    }

    var letter: LocalizedStringResource {
        switch self {
        case .saturday: LocalizedStringResource("س", comment: "اختصار السبت في السلسلة")
        case .sunday: LocalizedStringResource("ح", comment: "اختصار الأحد في السلسلة")
        case .monday: LocalizedStringResource("ن", comment: "اختصار الاثنين في السلسلة")
        case .tuesday: LocalizedStringResource("ث", comment: "اختصار الثلاثاء في السلسلة")
        case .wednesday: LocalizedStringResource("ر", comment: "اختصار الأربعاء في السلسلة")
        case .thursday: LocalizedStringResource("خ", comment: "اختصار الخميس في السلسلة")
        case .friday: LocalizedStringResource("ج", comment: "اختصار الجمعة في السلسلة")
        }
    }

    /// الاسم الكامل لـ VoiceOver
    var name: LocalizedStringResource {
        switch self {
        case .saturday: LocalizedStringResource("السبت", comment: "اسم اليوم لـ VoiceOver")
        case .sunday: LocalizedStringResource("الأحد", comment: "اسم اليوم لـ VoiceOver")
        case .monday: LocalizedStringResource("الاثنين", comment: "اسم اليوم لـ VoiceOver")
        case .tuesday: LocalizedStringResource("الثلاثاء", comment: "اسم اليوم لـ VoiceOver")
        case .wednesday: LocalizedStringResource("الأربعاء", comment: "اسم اليوم لـ VoiceOver")
        case .thursday: LocalizedStringResource("الخميس", comment: "اسم اليوم لـ VoiceOver")
        case .friday: LocalizedStringResource("الجمعة", comment: "اسم اليوم لـ VoiceOver")
        }
    }
}

// MARK: - مصدر البيانات

/// من هنا تجي بيانات التقدم. لما نربط مع الألعاب نسوي نسخة جديدة منه.
protocol ProfileProgressProviding {
    func currentProgress() -> ProfileProgress
}

/// بيانات تجريبية للـ Preview بس
struct SampleProfileProgress: ProfileProgressProviding {
    func currentProgress() -> ProfileProgress {
        ProfileProgress(wordsGameStars: 8, sentencesGameStars: 6, playedDays: [1, 2, 3], streakDays: 3)
    }
}

// MARK: - نجوم الألعاب الفردية (للشارات في «حسابي»)
// العصفور (لعبة الكلمات) والسيارة (لعبة الجمل) يضيفون نجومهم لما تخلص الجولة.

enum GameStars {
    static let wordsKey = "wordsGameStars"
    static let sentencesKey = "sentencesGameStars"

    static func words(in defaults: UserDefaults = .standard) -> Int { defaults.integer(forKey: wordsKey) }
    static func sentences(in defaults: UserDefaults = .standard) -> Int { defaults.integer(forKey: sentencesKey) }

    static func addWords(_ stars: Int, in defaults: UserDefaults = .standard) {
        guard stars > 0 else { return }
        defaults.set(words(in: defaults) + stars, forKey: wordsKey)
    }

    static func addSentences(_ stars: Int, in defaults: UserDefaults = .standard) {
        guard stars > 0 else { return }
        defaults.set(sentences(in: defaults) + stars, forKey: sentencesKey)
    }
}

// MARK: - الأيام اللي لعب فيها المستخدم (السلسلة والتقدم الأسبوعي)
// ⚠︎ المفتاح "practiceDays" مشترك مع الألعاب. اللعبة تنادي DailyActivity.recordPractice() لما تخلص.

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
            wordsGameStars: GameStars.words(in: defaults),
            sentencesGameStars: GameStars.sentences(in: defaults),
            playedDays: Set(played),
            // السلسلة أسبوعية: كم يوم لعب هالأسبوع (السبت ← الجمعة)، وتبدأ من جديد كل أسبوع.
            // اليوم اللي يفوته ما يصفّرها.
            streakDays: played.count,
            groupSessionsCount: GroupSessionStore.count(in: defaults),
            groupAverageBenefit: GroupSessionStore.averageBenefit(in: defaults),
            groupAverageConfidence: GroupSessionStore.averageConfidence(in: defaults)
        )
    }
}
