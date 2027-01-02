//
//  SalisLayout.swift
//  salis
//
//  المسافات والمقاسات (٠٣)، الحدود والزوايا (٠٤)، والأيقونات (٠٦) — من الستايل قايد.
//

import SwiftUI

// MARK: - ٠٣ المسافات — شبكة الـ ٤

/// ✓ 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40   ✕ 5 · 10 · 15 · 22 · 30
enum SalisSpacing {
    static let xxs: CGFloat = 4
    static let xs:  CGFloat = 8
    static let sm:  CGFloat = 12
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 20
    static let xl:  CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 40

    /// البادنق · 16 — المسافة داخل الكرت
    static let cardPadding: CGFloat = 16
    /// القاتر · 12 — المسافة بين العناصر
    static let gutter: CGFloat = 12
    /// الماجن · 20 — من طرف الشاشة
    static let screenMargin: CGFloat = 20
}

// MARK: - ٠٣ المقاسات

enum SalisSize {
    /// الزر الرئيسي · ارتفاع 56
    static let primaryButtonHeight: CGFloat = 56
    /// زر ثانوي · ارتفاع 44
    static let secondaryButtonHeight: CGFloat = 44
    /// زر أيقونة · دائرة 40
    static let iconButton: CGFloat = 40
    /// أقل مساحة لمس · 44×44 (قاعدة Apple للـ Accessibility)
    static let minTouchTarget: CGFloat = 44
}

// MARK: - ٠٤ الزوايا

/// ✓ نفس العنصر = نفس الزاوية   ✕ كل كرت بزاوية مختلفة
enum SalisRadius {
    static let xs:   CGFloat = 4
    /// رقم · 8
    static let badge:  CGFloat = 8
    /// زر · 12
    static let button: CGFloat = 12
    /// كرت · 16
    static let card:   CGFloat = 16
    /// نافذة وشيت · 24
    static let sheet:  CGFloat = 24
    // «بيل» (Pill) · دائري → استخدمي Capsule()
}

// MARK: - ٠٤ سماكة الحدود

enum SalisBorder {
    /// 1 · عادي — حد الكروت والنوافذ
    static let regular: CGFloat = 1
    /// 2 · مختار
    static let selected: CGFloat = 2
    // 4 · ثقيل — لا تستخدمه
}

// MARK: - ٠٦ الأيقونات

/// أيقونات SF Symbols · مفرّغة · خط 2 · لون واحد
/// ✕ خلط أيقونات معبّاة ومفرّغة
enum SalisIcon {
    /// الأيقونة العادية داخل زر الأيقونة · 20
    static let regular: CGFloat = 20
    /// أيقونة الإغلاق X · 16
    static let close: CGFloat = 16
    /// أيقونة كبيرة · 24
    static let large: CGFloat = 24
    /// خلفية زر الأيقونة · أبيض شفاف ١٠٪
    static let buttonBackgroundOpacity: Double = 0.1
}

// MARK: - ٠٢ الخطوط (مبنية على Text Styles عشان Dynamic Type)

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

// MARK: - مسميات الأزرار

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


// MARK: - iPad

/// The app is designed for iPhone. On iPad the screens stretched to the full width and
/// looked uneven, so the app shows in a phone-width column in the middle, the sides dark.
private struct IPadColumn: ViewModifier {
    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color("Navy800").ignoresSafeArea())
        } else {
            content
        }
    }
}

extension View {
    /// iPad: show the screen in a phone-width column (iPhone: no change).
    func iPadColumn() -> some View { modifier(IPadColumn()) }
}
