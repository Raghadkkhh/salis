//
//  DiwaniyaTopic.swift
//  salis
//
//  Topics for "دور سالفة" in the Diwaniya (11-B).
//  Light, everyday topics only: nothing psychological or personal-sensitive.
//  Later the shared list can come from CloudKit; for now it lives here.
//

import Foundation

enum DiwaniyaCategory: String, CaseIterable, Identifiable {
    case aboutYou = "عن نفسك"
    case daily = "يومي"
    case work = "شغل ومقابلات"
    case travel = "سفر"
    case situations = "مواقف"

    var id: String { rawValue }

    /// Gender-neutral wording (questions or noun phrases), since we don't know who reads it.
    /// The reviewed list inside the app (also the fallback when CloudKit has nothing).
    var localTopics: [String] {
        switch self {
        case .aboutYou:
            return ["وش هواية تحبها، ومن متى بديتها؟",
                    "وش أكلتك المفضلة، وليش؟",
                    "لو عندك يوم فاضي كامل، وش تسوي فيه؟"]
        case .daily:
            return ["وش أول شي سويته اليوم الصبح؟",
                    "وش أحلى قهوة أو شاي شربته هالأسبوع؟",
                    "وش خطتك لنهاية الأسبوع؟"]
        case .work:
            return ["تعريف سريع بنفسك كأنها مقابلة وظيفية، في دقيقة وحدة.",
                    "وش أكثر شي تحبه في شغلك أو دراستك؟",
                    "كيف تطلب إجازة من مديرك؟ جرّب تقولها."]
        case .travel:
            return ["وش أحلى مكان زرته، وليش عجبك؟",
                    "لو تسافر بكرة، وين تروح؟",
                    "كيف تطلب أكلك في مطعم برا البلد؟ جرّب تقولها."]
        case .situations:
            return ["اتصال على مطعم لحجز طاولة لأربعة أشخاص.",
                    "سؤال أحد في الشارع عن أقرب صيدلية.",
                    "طلب من الكاشير يغيّر طلبك لأنه غلط."]
        }
    }
}
