//
//  HomeTopBar.swift
//  salis
//
//  الشريط العلوي في الهوم: الأفاتار (يمين) وزر المعلومات (يسار).
//  الـ View ما يقرر وش يصير لما ينضغط — يبلّغ الـ ViewModel عن طريق onAvatarTap و onInfoTap.
//

import SwiftUI

struct HomeTopBar: View {
    var onAvatarTap: () -> Void = {}
    var onInfoTap: () -> Void = {}

    /// الأفاتار المختار (مشترك مع «حسابي» وشاشات لمياء) — يتحدث على طول لما يتغير
    @AppStorage(PlayerStorageKey.avatar) private var selectedAvatar = Avatar.fallback.rawValue

    /// مقاس الأفاتار في التصميم = 44 (نفس أقل مساحة لمس)
    private let avatarSize = SalisSize.minTouchTarget

    var body: some View {
        // في RTL أول عنصر يطلع على اليمين
        HStack {
            avatarButton
            Spacer()
            infoButton
        }
        .frame(height: SalisSize.minTouchTarget)
        .padding(.horizontal, SalisSpacing.screenMargin)
    }

    // MARK: - الأفاتار → الملف الشخصي

    private var avatarButton: some View {
        Button {
            onAvatarTap()
        } label: {
            PlayerAvatar(avatar: Avatar(storedValue: selectedAvatar), size: avatarSize)
                .overlay(
                    Circle().strokeBorder(SalisColors.yellow500, lineWidth: SalisBorder.selected)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("الملف الشخصي", comment: "زر الأفاتار في الهوم — يفتح الملف الشخصي"))
    }

    // MARK: - زر المعلومات → عن سلس

    private var infoButton: some View {
        Button {
            onInfoTap()
        } label: {
            // حرف «i» رفيع وصغير مثل التصميم (أيقونة SF «info» كانت كبيرة وفيها زوائد)
            Text(verbatim: "i")
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(SalisColors.indigo50)
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                // الستايل قايد: خلفية زر الأيقونة فاتحة بشفافية ١٠٪، بدون حد ولا ظل
                .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                // الدائرة 40 بس مساحة اللمس 44
                .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("عن سلس", comment: "زر المعلومات في الهوم — يفتح شيت عن سلس"))
    }
}

// MARK: - Preview

#Preview {
    ZStack(alignment: .top) {
        HomeBackground()
        HomeTopBar()
            .padding(.top, SalisSpacing.sm)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
