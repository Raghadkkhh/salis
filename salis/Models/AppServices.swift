//
//  AppServices.swift
//  salis
//
//  All text (L10n), the app language, Arabic digits, and saving onboarding.
//  Arabic text is the default value, so it shows even without a string catalog.
//

import Foundation
import SwiftUI

extension Int {
    /// The number in Arabic digits, e.g. 2 → "٢", as in the design.
    var arabicDigits: String {
        let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
        return String(String(self).map { character in
            if let value = character.wholeNumberValue, value >= 0, value <= 9 {
                return digits[value]
            }
            return character
        })
    }
}

enum AppLanguage {
    static let supported: [String] = ["ar"]
    static let primary = "ar"

    static var current: String {
        let preferred = Bundle.main.preferredLocalizations.first ?? primary
        return supported.contains(preferred) ? preferred : primary
    }

    static var locale: Locale { Locale(identifier: current) }

    static var layoutDirection: LayoutDirection {
        current == "ar" ? .rightToLeft : .leftToRight
    }
}

enum L10n {
    enum App {
        static let name = LocalizedStringResource("app.name", defaultValue: "سَلِس")
    }

    enum Common {
        static let continueAction = LocalizedStringResource("common.continue", defaultValue: "كمّل")
    }

    enum Splash {
        static let accessibility = LocalizedStringResource("splash.a11y", defaultValue: "سَلِس، جاري فتح التطبيق")
    }

    enum Welcome {
        static let message = LocalizedStringResource("welcome.message", defaultValue: "أهلًا بك في سلس، تطبيق مساند لذوي التأتأة، طُوّر بمساعدة أخصائية تخاطب.")
        static let highlightSolo = LocalizedStringResource("welcome.highlight.solo", defaultValue: "لعب فردي")
        static let highlightGroup = LocalizedStringResource("welcome.highlight.group", defaultValue: "لعب جماعي")
        static let highlightProgress = LocalizedStringResource("welcome.highlight.progress", defaultValue: "رحلة تقدّم")
        static let cta = LocalizedStringResource("welcome.cta", defaultValue: "يلا نبدأ")
        static let ctaHint = LocalizedStringResource("welcome.cta.hint", defaultValue: "ينقلك إلى صفحة الدعاء")
        static let waveLabel = LocalizedStringResource("welcome.wave.a11y", defaultValue: "موجة صوت، شعار سلس")
    }

    enum Prayer {
        static let reference = LocalizedStringResource("prayer.reference", defaultValue: "سورة طه · ٢٥–٢٨")
        static let accessibilityHint = LocalizedStringResource("prayer.a11y.hint", defaultValue: "اضغط مرتين للمتابعة")
    }

    enum Verse {
        static let phrase1 = LocalizedStringResource("verse.1.text", defaultValue: "رَبِّ اشْرَحْ لِي صَدْرِي")
        static let phrase2 = LocalizedStringResource("verse.2.text", defaultValue: "وَيَسِّرْ لِي أَمْرِي")
        static let phrase3 = LocalizedStringResource("verse.3.text", defaultValue: "وَاحْلُلْ عُقْدَةً مِنْ لِسَانِي")
        static let phrase4 = LocalizedStringResource("verse.4.text", defaultValue: "يَفْقَهُوا قَوْلِي")
        static let meaning1 = LocalizedStringResource("verse.1.meaning", defaultValue: "دعاء بالطمأنينة وسعة الصدر قبل أي حديث.")
        static let meaning2 = LocalizedStringResource("verse.2.meaning", defaultValue: "كل خطوة صغيرة في التدريب تيسير، حتى لو كانت هادئة وبطيئة.")
        static let meaning3 = LocalizedStringResource("verse.3.meaning", defaultValue: "دعا به موسى عليه السلام حين طلب العون في الكلام، فلست وحدك.")
        static let meaning4 = LocalizedStringResource("verse.4.meaning", defaultValue: "الغاية أن يصل كلامك ويُفهم، لا أن يكون مثاليًا.")
    }

    enum BeforeWeStart {
        static let title = LocalizedStringResource("before.title", defaultValue: "وقفة قبل أن نبدأ")
        static let subtitle = LocalizedStringResource("before.subtitle", defaultValue: "تأمل الآيات التالية:")
        static let note = LocalizedStringResource("before.note", defaultValue: "ربطنا بعض المعاني التي تحملها الآيات برحلة التواصل والتدريب في تطبيق سلس، دون أن يكون ذلك تفسيرًا للآيات.")
        static let continueHint = LocalizedStringResource("before.continue.hint", defaultValue: "ينقلك لتحديد أهدافك")
        static let revealHint = LocalizedStringResource("before.reveal.hint", defaultValue: "اضغط لعرض كل الآيات")
    }

    enum Goals {
        static let title = LocalizedStringResource("goals.title", defaultValue: "حدد أهدافك")
        static let subtitle = LocalizedStringResource("goals.subtitle", defaultValue: "اختر اللي يهمك، تقدر تختار أكثر من هدف.")
        static let selected = LocalizedStringResource("goals.selected", defaultValue: "محدد")
        static let notSelected = LocalizedStringResource("goals.notSelected", defaultValue: "غير محدد")
        static let disabledHint = LocalizedStringResource("goals.continue.disabledHint", defaultValue: "اختر هدف واحد على الأقل عشان تكمّل")

        static func counter(selected: String, total: String) -> LocalizedStringResource {
            LocalizedStringResource("goals.counter", defaultValue: "اخترت \(selected) من \(total)")
        }

        static let other = LocalizedStringResource("goal.other", defaultValue: "هدف آخر")
        static let otherNote = LocalizedStringResource("goal.other.note", defaultValue: "رأيك يساهم في تطوير التطبيق وتحسين تجربتك وتجربة المستخدمين مستقبلًا. نشكرك على مشاركتك")
        static let otherPlaceholder = LocalizedStringResource("goal.other.placeholder", defaultValue: "اكتب هدفك هنا")
        static let strategies = LocalizedStringResource("goal.strategies", defaultValue: "ممارسة الاستراتيجيات المكتسبة في جلسات التخاطب")
        static let confidence = LocalizedStringResource("goal.confidence", defaultValue: "زيادة الثقة أثناء التواصل")
        static let daily = LocalizedStringResource("goal.daily", defaultValue: "التدرب على المحادثات اليومية")
        static let professional = LocalizedStringResource("goal.professional", defaultValue: "الاستعداد للمواقف المهنية")
        static let consistency = LocalizedStringResource("goal.consistency", defaultValue: "الاستمرار في التدريب بين الجلسات")
    }

    enum Home {
        static let title = LocalizedStringResource("home.title", defaultValue: "أهلًا بك في سلس")
        static let goals = LocalizedStringResource("home.goals", defaultValue: "أهدافك")
        static let birdTest = LocalizedStringResource("home.birdTest", defaultValue: "تجربة لعبة العصفور")
        static let reset = LocalizedStringResource("home.reset", defaultValue: "إعادة البداية (للتجربة)")
    }
}

// MARK: - Saving onboarding

struct OnboardingStorage {
    private let defaults: UserDefaults

    private enum Key {
        static let isDone = "salis.onboarding.isDone"
        static let goals = "salis.onboarding.goals"
        static let completedAt = "salis.onboarding.completedAt"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Returns nil if onboarding was never finished.
    func load() -> UserProfile? {
        guard defaults.bool(forKey: Key.isDone) else { return nil }
        let rawGoals = defaults.stringArray(forKey: Key.goals) ?? []
        let goals = rawGoals.compactMap { Goal(rawValue: $0) }
        let date = defaults.object(forKey: Key.completedAt) as? Date ?? Date()
        return UserProfile(goals: goals, completedAt: date)
    }

    func save(_ profile: UserProfile) {
        defaults.set(profile.goals.map { $0.rawValue }, forKey: Key.goals)
        defaults.set(profile.completedAt, forKey: Key.completedAt)
        defaults.set(true, forKey: Key.isDone)
    }

    func clear() {
        defaults.removeObject(forKey: Key.isDone)
        defaults.removeObject(forKey: Key.goals)
        defaults.removeObject(forKey: Key.completedAt)
        defaults.removeObject(forKey: "salis.onboarding.otherGoal")
    }
}
