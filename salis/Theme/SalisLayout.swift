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
    static let none: CGFloat = 0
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

    /// الرسومات (القصص) · من 120 إلى 240
    static let illustrationRange: ClosedRange<CGFloat> = 120...240
}
