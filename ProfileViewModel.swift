//
//  ProfileViewModel.swift
//  salis
//
//  منطق صفحة «حسابي» (7-A) ونافذة «اختر شخصيتك» (7-B).
//  طبقة ViewModel في MVVM.
//
//  الاسم والأفاتار ينحفظون في UserDefaults بنفس مفاتيح @AppStorage المشتركة
//  (PlayerStorageKey)، فالهوم وشاشات لمياء يتحدثون على طول.
//

import SwiftUI

@Observable
final class ProfileViewModel {
    private(set) var name: String
    private(set) var avatar: Avatar
    private(set) var progress: ProfileProgress

    /// هل نافذة «اختر شخصيتك» ظاهرة
    var isAvatarPickerPresented = false
    /// هل نافذة تعديل الاسم ظاهرة
    var isRenamePresented = false
    /// النص اللي يكتبه المستخدم في نافذة تعديل الاسم
    var draftName = ""

    @ObservationIgnored private let progressSource: ProfileProgressProviding
    @ObservationIgnored private let defaults: UserDefaults

    init(progressSource: ProfileProgressProviding = EmptyProfileProgress(),
         defaults: UserDefaults = .standard) {
        self.progressSource = progressSource
        self.defaults = defaults
        self.name = defaults.string(forKey: PlayerStorageKey.name) ?? ""
        let storedAvatar = defaults.object(forKey: PlayerStorageKey.avatar) as? Int ?? Avatar.fallback.rawValue
        self.avatar = Avatar(storedValue: storedAvatar)
        self.progress = progressSource.currentProgress()
    }

    // MARK: - التقدم

    var todayIndex: Int { ProfileWeekday.todayIndex() }
    var streak: Int { progress.streak(today: todayIndex) }

    func refresh() {
        progress = progressSource.currentProgress()
    }

    // MARK: - الأفاتار

    func showAvatarPicker() { isAvatarPickerPresented = true }
    func hideAvatarPicker() { isAvatarPickerPresented = false }

    /// يحفظ الاختيار على طول (الهوم وشاشات لمياء يقرون نفس المفتاح)
    func select(_ newAvatar: Avatar) {
        guard newAvatar != avatar else { return }
        avatar = newAvatar
        defaults.set(newAvatar.rawValue, forKey: PlayerStorageKey.avatar)
    }

    // MARK: - الاسم

    func startRenaming() {
        draftName = name
        isRenamePresented = true
    }

    /// يحفظ الاسم الجديد (ويتجاهل الفاضي)
    func saveName() {
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        name = trimmed
        defaults.set(trimmed, forKey: PlayerStorageKey.name)
    }
}
