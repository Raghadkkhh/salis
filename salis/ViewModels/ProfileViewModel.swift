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
    /// النص اللي يكتبه المستخدم في نافذة تعديل الاسم (ما يزيد عن ٢٠ حرف)
    var draftName = "" {
        didSet {
            if draftName.count > Self.maxNameLength {
                draftName = String(draftName.prefix(Self.maxNameLength))
            }
        }
    }

    /// أقصى طول للاسم
    static let maxNameLength = 20

    @ObservationIgnored private let progressSource: ProfileProgressProviding
    @ObservationIgnored private let defaults: UserDefaults

    init(progressSource: ProfileProgressProviding = ActivityProfileProgress(),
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
    var streak: Int { progress.streakDays }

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

    /// زر «حفظ» يشتغل بس لو فيه اسم
    var canSaveName: Bool {
        !draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// يحفظ الاسم الجديد ويسكّر النافذة (ويتجاهل الفاضي)
    func saveName() {
        guard canSaveName else { return }
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        name = trimmed
        defaults.set(trimmed, forKey: PlayerStorageKey.name)
        isRenamePresented = false
    }

    /// يسكّر النافذة بدون حفظ
    func cancelRenaming() {
        isRenamePresented = false
    }
}
