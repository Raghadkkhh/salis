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
    /// الأيام اللي لعب فيها هالأسبوع: 0 = السبت … 6 = الجمعة
    var playedDays: Set<Int> = []
    /// عدد الجلسات الجماعية اللي جاوب بعدها على أسئلة التقييم
    var groupSessionsCount = 0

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

    /// عدد الأيام المتتالية اللي لعب فيها لين اليوم (أو لين أمس لو ما لعب اليوم للحين)
    func streak(today: Int) -> Int {
        var day = playedDays.contains(today) ? today : today - 1
        var count = 0
        while day >= 0, playedDays.contains(day) {
            count += 1
            day -= 1
        }
        return count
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

/// الوضع الحالي: كل شي صفر (نفس تصميم 7-A)
struct EmptyProfileProgress: ProfileProgressProviding {
    func currentProgress() -> ProfileProgress { ProfileProgress() }
}

/// بيانات تجريبية للـ Preview بس
struct SampleProfileProgress: ProfileProgressProviding {
    func currentProgress() -> ProfileProgress {
        ProfileProgress(wordsGameStars: 8, sentencesGameStars: 6, playedDays: [1, 2, 3])
    }
}
