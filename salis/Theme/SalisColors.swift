//
//  SalisColors.swift
//  salis
//
//  مصدر واحد لكل ألوان التطبيق (Design System).
//  كل لون هنا مربوط بالاسم نفسه الموجود في Assets.xcassets.
//

import SwiftUI

/// ألوان تطبيق سلس — استخدميها هكذا: `SalisColors.coral500`
enum SalisColors {

    // MARK: - Indigo (البنفسجي المزرق)
    static let indigo50  = Color("Indigo50")
    static let indigo100 = Color("Indigo100")
    static let indigo200 = Color("Indigo200")
    static let indigo300 = Color("Indigo300")
    static let indigo400 = Color("Indigo400")
    static let indigo500 = Color("Indigo500")

    // MARK: - Navy (الكحلي)
    /// النافذة والشيت (المستوى ٣) · #241D7A
    static let navy600 = Color("Navy600")
    /// سطح ٢ · الكروت المتداخلة · #221B70
    static let navy700 = Color("Navy700")
    /// الخلفية الأساسية (المستوى ١) · #16115E
    static let navy800 = Color("Navy800")

    // MARK: - Coral (المرجاني)
    static let coral400 = Color("Coral400")
    static let coral500 = Color("Coral500")

    // MARK: - Yellow (الأصفر)
    static let yellow100 = Color("Yellow100")
    static let yellow300 = Color("Yellow300")
    static let yellow500 = Color("Yellow500")
    static let yellow600 = Color("Yellow600")

    // MARK: - Surfaces (الأسطح)
    static let cardSurface = Color("CardSurface")
    /// أسود — لون معتمد لخلفيات الألعاب (العصفور، الطريق، النار):
    /// داخل اللعبة نفسها، وفي تدرج كروتها بالهوم (glowBottom ← black ← glowBottom) · #000000
    static let black = Color("GameBlack")

    // MARK: - Glow (ألوان التوهج)
    static let glowTop    = Color("GlowTop")
    static let glowBottom = Color("GlowBottom")
    static let glowPlum   = Color("GlowPlum")
    static let glowRose   = Color("GlowRose")

    // MARK: - Welcome (خلفية الترحيب)
    static let welcomeTop    = Color("WelcomeTop")
    static let welcomeBottom = Color("WelcomeBottom")
}

// MARK: - Gradients (التدرجات الجاهزة)

extension SalisColors {

    /// خلفية شاشة الترحيب
    static let welcomeGradient = LinearGradient(
        colors: [welcomeTop, welcomeBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    /// خلفية التوهج العامة
    static let glowGradient = LinearGradient(
        colors: [glowTop, glowBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    /// توهج دافئ (بنفسجي → وردي)
    static let warmGlowGradient = LinearGradient(
        colors: [glowPlum, glowRose],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
