//
//  AvatarPickerOverlay.swift
//  salis
//
//  نافذة «اختر شخصيتك» (7-B): بطاقة في نص الشاشة فيها كاروسيل للأفاتارات الست.
//  - المختار في النص (100) بحد أصفر، والجانبيين أصغر (80) وباهتين بحد indigo500.
//  - الكاروسيل يلف (بعد السادس يجي الأول) مثل التصميم.
//  - الضغط على جانبي أو السحب يغيّر الاختيار، وينحفظ على طول.
//  - الضغط برّا البطاقة أو على ✕ يسكّرها.
//

import SwiftUI

struct AvatarPickerOverlay: View {
    let selected: Avatar
    let onSelect: (Avatar) -> Void
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragOffset: CGFloat = 0

    private let avatars = Avatar.allCases
    /// ⚠︎ المقاسات من التصميم (ما لها توكن)
    private let centerSize: CGFloat = 100
    private let sideScale: CGFloat = 0.8
    private let step: CGFloat = 112
    private let swipeThreshold: CGFloat = 40

    private var animation: Animation? { reduceMotion ? nil : .spring(duration: 0.35) }
    private var selectedIndex: Int { avatars.firstIndex(of: selected) ?? 0 }

    var body: some View {
        ZStack {
            // الخلفية المعتمة — الضغط عليها يسكّر
            SalisColors.glowBottom.opacity(0.45) // ⚠︎
                .ignoresSafeArea()
                .onTapGesture { onClose() }
                .accessibilityHidden(true)

            card
                .padding(.horizontal, SalisSpacing.md)
        }
    }

    // MARK: - البطاقة

    private var card: some View {
        VStack(spacing: 0) {
            header
            carousel
                .padding(.top, SalisSpacing.md)
            dots
                .padding(.top, SalisSpacing.md)
                .padding(.bottom, SalisSpacing.xl)
        }
        .background(
            RoundedRectangle(cornerRadius: SalisRadius.sheet, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    // تدرج بنفسجي مثل التصميم (⚠︎ الشفافية ما لها توكن)
                    RoundedRectangle(cornerRadius: SalisRadius.sheet, style: .continuous)
                        .fill(LinearGradient(colors: [SalisColors.glowTop, SalisColors.indigo500],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .opacity(0.85)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.sheet, style: .continuous)
                .strokeBorder(SalisColors.indigo50.opacity(0.18), lineWidth: SalisBorder.regular) // ⚠︎
        )
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var header: some View {
        ZStack {
            Text("اختر شخصيتك", comment: "عنوان نافذة اختيار الأفاتار (7-B)")
                .font(SalisFont.subtitle)
                .foregroundStyle(SalisColors.indigo50)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Spacer()
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: SalisIcon.close, weight: .semibold))
                        .foregroundStyle(SalisColors.indigo50)
                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                        .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                        .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("إغلاق", comment: "زر إغلاق نافذة اختيار الأفاتار"))
            }
        }
        .padding(.horizontal, SalisSpacing.md)
        .padding(.top, SalisSpacing.md)
    }

    // MARK: - الكاروسيل

    private var carousel: some View {
        ZStack {
            ForEach(Array(avatars.enumerated()), id: \.element.id) { index, avatar in
                avatarButton(avatar, distance: wrappedDistance(index))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: centerSize + SalisSpacing.xs)
        .clipped()
        // الإزاحات محسوبة يدوي، فنثبت الاتجاه (RTL: التالي يطلع يسار)
        .environment(\.layoutDirection, .leftToRight)
        .contentShape(Rectangle())
        .gesture(swipe)
        .animation(animation, value: selected)
    }

    /// المسافة بين الأفاتار والمختار مع اللف: للست تطلع 0، 1، 2، 3، -2، -1
    /// (يعني السادس يطلع جنب الأول على اليمين، مثل التصميم)
    private func wrappedDistance(_ index: Int) -> Int {
        let count = avatars.count
        let distance = ((index - selectedIndex) % count + count) % count
        return distance > count / 2 ? distance - count : distance
    }

    @ViewBuilder
    private func avatarButton(_ avatar: Avatar, distance: Int) -> some View {
        let isCenter = distance == 0
        let isVisible = abs(distance) <= 1

        Button {
            withAnimation(animation) { onSelect(avatar) }
        } label: {
            PlayerAvatar(avatar: avatar, size: centerSize)
                .overlay(
                    Circle().strokeBorder(
                        isCenter ? SalisColors.yellow500 : SalisColors.indigo500,
                        lineWidth: isCenter ? 3 : SalisBorder.selected // ⚠︎ حلقة المختار 3 من التصميم
                    )
                )
        }
        .buttonStyle(.plain)
        .scaleEffect(isCenter ? 1 : sideScale)
        .opacity(isCenter ? 1 : (isVisible ? 0.55 : 0))
        // RTL: الرقم الأكبر يروح يسار
        .offset(x: -CGFloat(distance) * step + dragOffset)
        .zIndex(isCenter ? 1 : 0)
        .allowsHitTesting(isVisible)
        .accessibilityHidden(!isVisible)
        .accessibilityLabel(Text(avatar.accessibilityName))
        .accessibilityAddTraits(isCenter ? .isSelected : [])
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                dragOffset = value.translation.width
            }
            .onEnded { value in
                withAnimation(animation) {
                    // السحب يمين يجيب اللي على اليسار = التالي
                    if value.translation.width > swipeThreshold {
                        onSelect(avatars[(selectedIndex + 1) % avatars.count])
                    } else if value.translation.width < -swipeThreshold {
                        onSelect(avatars[(selectedIndex - 1 + avatars.count) % avatars.count])
                    }
                    dragOffset = 0
                }
            }
    }

    // MARK: - النقاط (أول نقطة يمين)

    private var dots: some View {
        HStack(spacing: SalisSpacing.xs) {
            ForEach(avatars) { avatar in
                let isOn = avatar == selected
                Capsule()
                    .fill(isOn ? SalisColors.yellow500 : SalisColors.indigo50.opacity(0.3)) // ⚠︎
                    .frame(width: isOn ? SalisSpacing.lg : SalisSpacing.xs, height: SalisSpacing.xs)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("الشخصية \(ProfileNumber.text(selectedIndex + 1)) من \(ProfileNumber.text(avatars.count))",
                                 comment: "VoiceOver لنقاط اختيار الأفاتار"))
    }
}

#Preview {
    @Previewable @State var avatar: Avatar = .boyShemagh

    ZStack {
        ProfileBackground()
        AvatarPickerOverlay(selected: avatar, onSelect: { avatar = $0 }, onClose: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
