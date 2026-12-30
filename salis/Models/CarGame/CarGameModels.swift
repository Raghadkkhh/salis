//
//  CarGameModels.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import Foundation
import SwiftUI

enum CarTuning {
    static let speed: CGFloat = 240
    static let perLetter: CGFloat = 40
    static let bumpGap: CGFloat = 80
    static let snapFraction: CGFloat = 0.25
    static let sentencesPerGame = 3
    static let betweenSentences = 1.8
}

enum CarState {
    case idle, calibrating, driving, atBump, sentenceDone, finished
}

struct OnsetResult {
    let word: String
    let connected: Bool
    let gentle: Bool
}

struct GameSentence {
    let id: String
    let phrases: [String]
}

enum CarGameProfile {
    static let nameKey = "playerName"

    static var userName: String {
        (UserDefaults.standard.string(forKey: nameKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static var hasSpeakableName: Bool {
        let name = userName
        guard !name.isEmpty else { return false }
        let hasArabic = name.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
        let hasLatin = name.unicodeScalars.contains { ($0.value >= 0x41 && $0.value <= 0x5A) || ($0.value >= 0x61 && $0.value <= 0x7A) }
        return hasArabic && !hasLatin
    }
}

extension GameSentence {

    static var pool: [GameSentence] {
        let name = CarGameProfile.userName
        let all = [
            GameSentence(id: "s01", phrases: ["عندي اختبار", "بكرة الصبح", "وأبغى أراجع"]),
            GameSentence(id: "s02", phrases: ["أنا في الطريق", "بعد شوي راح", "أوصل إن شاء الله"]),
            GameSentence(id: "s03", phrases: ["أبغى أغيّر موعدي", "من الأحد", "إلى الثلاثاء"]),
            GameSentence(id: "s04", phrases: ["أقدر أدفع", "بالبطاقة الحين", "ولا لازم كاش"]),
            GameSentence(id: "s05", phrases: ["أبغى أفهم", "الطريقة هذي", "خطوة بخطوة"]),
            GameSentence(id: "s06", phrases: ["عندي اجتماع", "بكرة الصبح", "وأبغى أستعد له"]),
            GameSentence(id: "s07", phrases: ["أبغى أفتح", "حساب جديد", "في البنك"]),
            GameSentence(id: "s08", phrases: ["أعتذر منك", "تأخرت عليكم", "بسبب الزحمة"]),
            GameSentence(id: "s09", phrases: ["ودي أشارك", "برأيي الشخصي", "في الموضوع هذا"]),
            GameSentence(id: "s10", phrases: ["أبغى أستفسر عن الباقة", "وسعرها الشهري"]),
            GameSentence(id: "s11", phrases: ["طلبي وصلني ناقص", "ممكن تتأكدون", "لو سمحتوا"]),
            GameSentence(id: "s12", phrases: ["عندي موعد في", "المستشفى بكرة العصر"]),
            GameSentence(id: "s13", phrases: ["وش رأيكم نجتمع", "كلنا يوم الخميس"]),
            GameSentence(id: "s14", phrases: ["الله يعطيك العافية", "على جهودك", "وأشكرك على وقتك"]),
            GameSentence(id: "s15", phrases: ["لو سمحت وين", "ألقى أقرب", "محطة بنزين"]),
            GameSentence(id: "s16", phrases: ["أنا اسمي \(name)", "وأنا عندي تأتأة"]),
            GameSentence(id: "s17", phrases: ["صباح الخير", "كيف الحال", "معك \(name)"]),
            GameSentence(id: "s18", phrases: ["أعجبني", "هذا المنتج", "بكم سعره"])
        ]
        guard CarGameProfile.hasSpeakableName else {
            return all.filter { $0.id != "s16" && $0.id != "s17" }
        }
        return all
    }
}

struct RoadLayout {
    var words: [String] = []
    var wordEnds: [CGFloat] = []
    var wordStarts: [CGFloat] = []
    var bumps: [CGFloat] = []
    var bumpAfterWord: [Int] = []
    var total: CGFloat = 0

    init(phrases: [String]) {
        var pos: CGFloat = 0
        bumps.append(0)
        bumpAfterWord.append(-1)
        pos += CarTuning.bumpGap
        for (k, phrase) in phrases.enumerated() {
            for w in phrase.split(separator: " ").map(String.init) {
                wordStarts.append(pos)
                pos += CGFloat(w.count) * CarTuning.perLetter
                words.append(w)
                wordEnds.append(pos)
            }
            if k < phrases.count - 1 {
                bumps.append(pos)
                bumpAfterWord.append(words.count - 1)
                pos += CarTuning.bumpGap
            }
        }
        total = pos
    }
    init() {}
}

struct StrategyInfo: Identifiable {
    let id = UUID()
    let assetName: String
    let icon: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
}

struct HowToStep: Identifiable {
    let id = UUID()
    let number: Int
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
}

enum CarGameIntroContent {

    static let sentencesCount = 3

    static let strategies: [StrategyInfo] = [
        StrategyInfo(assetName: "StrategyProlong", icon: "arrow.left.and.right",
                     title: "إطالة الكلام",
                     detail: "مدّ الأصوات برفق دون استعجال."),
        StrategyInfo(assetName: "StrategyRate", icon: "speedometer",
                     title: "التحكم في معدل الكلام",
                     detail: "حافظ على وتيرة مناسبة لك."),
        StrategyInfo(assetName: "StrategyVoicing", icon: "waveform.path",
                     title: "التصويت المستمر",
                     detail: "حافظ على تدفق الصوت بين الكلمات.")
    ]

    static let steps: [HowToStep] = [
        HowToStep(number: 1, title: "شاهد", detail: "شرح اللعبة"),
        HowToStep(number: 2, title: "انطق الجُملة", detail: "بالاستراتيجية"),
        HowToStep(number: 3, title: "قف عند المطب", detail: "شهيق ثم زفير")
    ]
}
