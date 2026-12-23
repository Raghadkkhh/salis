//
//  PlayerProfile.swift
//  salis
//
//  بيانات اللاعب المشتركة بين الشاشات: الأفاتار والاسم.
//  طبقة Model في MVVM.
//
//  ⚠︎ مفاتيح الحفظ متفق عليها مع لمياء (شاشات الألعاب الجماعية) — لا تغيرينها بدون ما تكلمينها.
//  الأفاتار نفسه (Avatar و PlayerAvatar) في Views/Shared/PlayerAvatar.swift — ملف لمياء، لا نعدّله.
//

import SwiftUI

/// مفاتيح UserDefaults / @AppStorage المشتركة
enum PlayerStorageKey {
    /// رقم الأفاتار المختار من 1 إلى 6 — `@AppStorage("selectedAvatar")`
    static let avatar = "selectedAvatar"
    /// اسم اللاعب — `@AppStorage("playerName")`
    static let name = "playerName"
}

extension Avatar {
    /// الأفاتار الافتراضي لو ما اختار المستخدم
    static let fallback: Avatar = .boyShemagh

    /// يحوّل الرقم المحفوظ لأفاتار (ولو الرقم غلط يرجع الافتراضي)
    init(storedValue: Int) {
        self = Avatar(rawValue: storedValue) ?? .fallback
    }

    /// وصف الأفاتار لـ VoiceOver
    var accessibilityName: LocalizedStringResource {
        switch self {
        case .boyShemagh:     LocalizedStringResource("ولد بشماغ", comment: "وصف الأفاتار ١ لـ VoiceOver")
        case .boyHoodie:      LocalizedStringResource("ولد لابس هودي", comment: "وصف الأفاتار ٢ لـ VoiceOver")
        case .boyGlasses:     LocalizedStringResource("ولد شعره كيرلي ولابس نظارة", comment: "وصف الأفاتار ٣ لـ VoiceOver")
        case .girlHijab:      LocalizedStringResource("بنت لابسة حجاب", comment: "وصف الأفاتار ٤ لـ VoiceOver")
        case .girlLongHair:   LocalizedStringResource("بنت شعرها طويل", comment: "وصف الأفاتار ٥ لـ VoiceOver")
        case .girlHeadphones: LocalizedStringResource("بنت لابسة سماعات", comment: "وصف الأفاتار ٦ لـ VoiceOver")
        }
    }
}
