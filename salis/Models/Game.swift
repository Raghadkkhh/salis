//
//  Game.swift
//  salis
//
//  بيانات الصفحة الرئيسية (Home 5-A → 5-D): الألعاب الأربع + أيام الأسبوع.
//  طبقة Model في MVVM: بيانات بس، بدون أي واجهة أو منطق عرض.
//
//  النصوص مكتوبة كـ LocalizedStringResource عشان تنضاف تلقائياً للترجمة.
//

import SwiftUI

// MARK: - نوع اللعبة

/// الألعاب الأربع بنفس ترتيب الكاروسيل (الأولى على اليمين لأن الشاشة RTL)
enum GameKind: String, CaseIterable, Identifiable, Hashable {
    case plane   // ممر الكلمات
    case road    // طريق الجُمل
    case taboo   // قول بس لا تقول
    case fire    // ديوانية سلس

    var id: String { rawValue }

    /// اسم الرسمة في Assets — مثال: "card-plane"
    var illustrationName: String { "card-\(rawValue)" }
}

// MARK: - فردية / جماعية

enum GameMode: Hashable {
    case solo
    case group

    /// النص اللي يطلع في الـ Tag فوق الكرت
    var label: LocalizedStringResource {
        switch self {
        case .solo:  LocalizedStringResource("فردية", comment: "Tag على كرت لعبة فردية")
        case .group: LocalizedStringResource("جماعية", comment: "Tag على كرت لعبة جماعية")
        }
    }
}

// MARK: - اللعبة

struct Game: Identifiable {
    let kind: GameKind
    let title: LocalizedStringResource
    let description: LocalizedStringResource
    let mode: GameMode
    let chips: [LocalizedStringResource]

    var id: GameKind { kind }
}

extension Game {
    /// الألعاب الأربع بالترتيب
    static let all: [Game] = [
        Game(
            kind: .plane,
            title: LocalizedStringResource("ممر الكلمات", comment: "عنوان لعبة الطيارة"),
            description: LocalizedStringResource("وجّه العصفور بصوتك، وابدأ كل كلمة بهدوء", comment: "وصف لعبة ممر الكلمات"),
            mode: .solo,
            chips: [
                LocalizedStringResource("٥ كلمات", comment: "عدد كلمات لعبة ممر الكلمات")
            ]
        ),
        Game(
            kind: .road,
            title: LocalizedStringResource("طريق الجُمل", comment: "عنوان لعبة الطريق"),
            description: LocalizedStringResource("قد السيارة بكلام هادي ومتواصل", comment: "وصف لعبة طريق الجمل"),
            mode: .solo,
            chips: [
                LocalizedStringResource("٣ جُمل", comment: "عدد جمل لعبة طريق الجمل")
            ]
        ),
        Game(
            kind: .taboo,
            title: LocalizedStringResource("قول بس لا تقول", comment: "عنوان لعبة الكلمات الممنوعة"),
            description: LocalizedStringResource("اشرح الكلمة لفريقك بدون الكلمات الممنوعة", comment: "وصف لعبة قول بس لا تقول"),
            mode: .group,
            chips: [
                LocalizedStringResource("٢-٦ لاعبين", comment: "عدد لاعبين لعبة قول بس لا تقول"),
                LocalizedStringResource("٣ دقائق للدور", comment: "وقت الدور في لعبة قول بس لا تقول")
            ]
        ),
        Game(
            kind: .fire,
            title: LocalizedStringResource("ديوانية سلس", comment: "عنوان لعبة السوالف"),
            description: LocalizedStringResource("خذ وقتك، الكل هنا يفهمك ويسمعك للآخر", comment: "وصف لعبة ديوانية سلس"),
            mode: .group,
            chips: [
                LocalizedStringResource("حتى ٦ مشاركين", comment: "عدد المشاركين في ديوانية سلس"),
                LocalizedStringResource("سوالف مفتوحة", comment: "نوع الكلام في ديوانية سلس")
            ]
        )
    ]
}

// MARK: - أيام الأسبوع

/// حالة اليوم في كرت التقدّم الأسبوعي
enum DayStatus: Hashable {
    case done        // تم — دائرة صفراء وفيها ✓
    case today       // اليوم — حلقة برتقالية
    case notStarted  // ما بدأ — دائرة فاضية

    /// تنقرأ في VoiceOver بعد اسم اليوم
    var accessibilityLabel: LocalizedStringResource {
        switch self {
        case .done:       LocalizedStringResource("تم", comment: "حالة يوم في التقدم الأسبوعي: خلص تمرينه")
        case .today:      LocalizedStringResource("اليوم", comment: "حالة يوم في التقدم الأسبوعي: هو اليوم الحالي")
        case .notStarted: LocalizedStringResource("ما بدأ", comment: "حالة يوم في التقدم الأسبوعي: ما تمرّن فيه")
        }
    }
}

enum Weekday: Int, CaseIterable, Identifiable {
    case sunday, monday, tuesday, wednesday, thursday, friday, saturday

    var id: Int { rawValue }

    /// الحرف اللي يطلع تحت الدائرة
    var letter: LocalizedStringResource {
        switch self {
        case .sunday:    LocalizedStringResource("ح", comment: "حرف يوم الأحد")
        case .monday:    LocalizedStringResource("ن", comment: "حرف يوم الاثنين")
        case .tuesday:   LocalizedStringResource("ث", comment: "حرف يوم الثلاثاء")
        case .wednesday: LocalizedStringResource("ر", comment: "حرف يوم الأربعاء")
        case .thursday:  LocalizedStringResource("خ", comment: "حرف يوم الخميس")
        case .friday:    LocalizedStringResource("ج", comment: "حرف يوم الجمعة")
        case .saturday:  LocalizedStringResource("س", comment: "حرف يوم السبت")
        }
    }

    /// الاسم الكامل — لـ VoiceOver
    var name: LocalizedStringResource {
        switch self {
        case .sunday:    LocalizedStringResource("الأحد", comment: "اسم يوم")
        case .monday:    LocalizedStringResource("الاثنين", comment: "اسم يوم")
        case .tuesday:   LocalizedStringResource("الثلاثاء", comment: "اسم يوم")
        case .wednesday: LocalizedStringResource("الأربعاء", comment: "اسم يوم")
        case .thursday:  LocalizedStringResource("الخميس", comment: "اسم يوم")
        case .friday:    LocalizedStringResource("الجمعة", comment: "اسم يوم")
        case .saturday:  LocalizedStringResource("السبت", comment: "اسم يوم")
        }
    }
}

struct DayProgress: Identifiable {
    let day: Weekday
    var status: DayStatus

    var id: Weekday.ID { day.id }
}

extension DayProgress {
    /// بيانات تجريبية مثل التصميم: ح تم، ن فاضي، ث تم، ر تم، خ اليوم، ج و س فاضية
    static let sampleWeek: [DayProgress] = [
        DayProgress(day: .sunday,    status: .done),
        DayProgress(day: .monday,    status: .notStarted),
        DayProgress(day: .tuesday,   status: .done),
        DayProgress(day: .wednesday, status: .done),
        DayProgress(day: .thursday,  status: .today),
        DayProgress(day: .friday,    status: .notStarted),
        DayProgress(day: .saturday,  status: .notStarted)
    ]
}

// MARK: - Preview (للتأكد من البيانات بس)

#Preview {
    List {
        Section("الألعاب") {
            ForEach(Game.all) { game in
                VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                    HStack {
                        Text(game.title).font(SalisFont.subtitle)
                        Spacer()
                        Text(game.mode.label).font(SalisFont.caption)
                    }
                    Text(game.description).font(SalisFont.secondary)
                    ForEach(Array(game.chips.enumerated()), id: \.offset) { _, chip in
                        Text(chip).font(SalisFont.caption)
                    }
                    Text(game.kind.illustrationName)
                        .font(SalisFont.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        Section("الأسبوع") {
            ForEach(DayProgress.sampleWeek) { day in
                HStack {
                    Text(day.day.letter).font(SalisFont.subtitle)
                    Text(day.day.name)
                    Spacer()
                    Text(day.status.accessibilityLabel).foregroundStyle(.secondary)
                }
            }
        }
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
