//
//  ProfileHeader.swift
//  salis
//
//  رأس «حسابي»: الأفاتار الكبير (مع زر قلم يفتح «اختر شخصيتك») والاسم (مع قلم لتعديله).
//  الأفاتار يُعرض بـ PlayerAvatar حق لمياء.
//

import SwiftUI

struct ProfileHeader: View {
    let avatar: Avatar
    let name: String
    let onEditAvatar: () -> Void
    let onEditName: () -> Void

    /// ⚠︎ مقاس الأفاتار الكبير 112 ما له توكن (صغّرناه من 128)
    private let avatarSize: CGFloat = 112

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            avatarButton
            nameRow
        }
        .frame(maxWidth: .infinity)
        .padding(.top, SalisSpacing.md)
    }

    private var avatarButton: some View {
        Button {
            onEditAvatar()
        } label: {
            PlayerAvatar(avatar: avatar, size: avatarSize)
                // في RTL الـ trailing = يسار، مثل التصميم
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "pencil")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(SalisColors.navy800)
                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                        .background(SalisColors.yellow500, in: Circle())
                        .overlay(Circle().strokeBorder(SalisColors.navy700, lineWidth: 4)) // ⚠︎ حلقة 4
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("غيّر الشخصية", comment: "زر تغيير الأفاتار في صفحة الحساب"))
        .accessibilityValue(Text(avatar.accessibilityName))
    }

    private var nameRow: some View {
        HStack(spacing: SalisSpacing.xs) {
            Group {
                if name.isEmpty {
                    // ⚠︎ حالة «ما كتب اسمه» مو مرسومة في التصميم
                    Text("اسمك", comment: "يطلع مكان الاسم لو المستخدم ما كتب اسمه")
                        .foregroundStyle(SalisColors.indigo200)
                } else {
                    Text(verbatim: name)
                        .foregroundStyle(SalisColors.indigo50)
                }
            }
            .font(SalisFont.largeTitle)
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            Button {
                onEditName()
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(SalisColors.indigo200)
                    .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("عدّل الاسم", comment: "زر تعديل الاسم في صفحة الحساب"))
        }
        // نفس عرض القلم من الجهة الثانية عشان الاسم يبقى في النص
        .padding(.leading, SalisSize.minTouchTarget)
    }
}

#Preview {
    VStack(spacing: SalisSpacing.xxl) {
        ProfileHeader(avatar: .boyShemagh, name: "محمد", onEditAvatar: {}, onEditName: {})
        ProfileHeader(avatar: .girlHijab, name: "", onEditAvatar: {}, onEditName: {})
    }
    .padding()
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
