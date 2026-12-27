//
//  SalisButtonLabels.swift
//  salis
//
//  مسميات الأزرار — من الستايل قايد (٠٣).
//  ✓ نفس الفعل = نفس الكلمة   ✕ احفظ وارجع · احفظ وأكمل · خلّني أكمل
//
//  مكتوبة كـ LocalizedStringResource عشان تنضاف تلقائياً للترجمة (Localization).
//  استخدميها هكذا: `Button(SalisButtonLabel.start) { ... }`
//

import Foundation

enum SalisButtonLabel {
    /// بداية لعبة
    static let start = LocalizedStringResource("انطلق", comment: "زر: بداية لعبة")
    /// الخطوة الجاية
    static let next = LocalizedStringResource("كمّل", comment: "زر: الخطوة الجاية")
    /// حفظ التقييم
    static let saveAndContinue = LocalizedStringResource("احفظ وكمّل", comment: "زر: حفظ التقييم")
    /// إعادة اللعبة
    static let playAgain = LocalizedStringResource("العب مرة ثانية", comment: "زر: إعادة اللعبة")
    /// الرجوع للعبة من نافذة الخروج
    static let continuePlaying = LocalizedStringResource("كمّل اللعب", comment: "زر: الرجوع للعبة من نافذة الخروج")
    /// أول شاشة في التطبيق
    static let letsBegin = LocalizedStringResource("يلا نبدأ", comment: "زر: أول شاشة في التطبيق")
}
