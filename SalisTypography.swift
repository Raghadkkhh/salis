//
//  SalisTypography.swift
//  salis
//
//  الخطوط — من الستايل قايد (٠٢).
//  خط واحد (SF Pro + SF Arabic = خط النظام). نغيّر المقاس والوزن، مو الخط.
//
//  كل الخطوط مبنية على Text Styles حق iOS عشان تكبر وتصغر مع
//  إعداد حجم الخط عند المستخدم (Dynamic Type) — مهم للـ Accessibility.
//

import SwiftUI

/// استخدميها هكذا: `.font(SalisFont.title)`
enum SalisFont {
    /// العنوان الكبير · 34 · Bold — مثال: «جاهز نتمرن اليوم؟»
    static let largeTitle = Font.system(.largeTitle, weight: .bold)

    /// عنوان الشاشة · 28 · Bold — مثال: «جاهز نتمرن اليوم؟» في الهوم
    static let title1 = Font.system(.title, weight: .bold)

    /// عنوان · 22 · Semibold — مثال: «ممر الكلمات»
    static let title = Font.system(.title2, weight: .semibold)

    /// عنوان فرعي · 20 · Semibold — مثال: «كيف تلعب؟»
    static let subtitle = Font.system(.title3, weight: .semibold)

    /// النص · 17 · Regular — مثال: «وجّه العصفور بصوتك…»
    static let body = Font.system(.body, weight: .regular)

    /// نص ثانوي · 15 · Regular — مثال: «ابدأ الصوت تدريجيًا وبلطف.»
    static let secondary = Font.system(.subheadline, weight: .regular)

    /// تعليق · 13 · Regular — مثال: «٥ كلمات · مستوى سهل»
    static let caption = Font.system(.footnote, weight: .regular)

    /// نص الأزرار · 17 · Semibold
    static let button = Font.system(.body, weight: .semibold)
}

// القاعدة: الوزن = التركيز.
// ✓ ركّز على شي واحد بالبولد   ✕ كل شي بولد
