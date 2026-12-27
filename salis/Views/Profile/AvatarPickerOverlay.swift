//
//  AvatarPickerOverlay.swift
//  salis
//
//  نافذة «اختر شخصيتك» (7-B): بطاقة في نص الشاشة فيها كاروسيل للأفاتارات الست.
//  - سكرول أفقي حق iOS: الأفاتارات تمشي مع الإصبع وتوقف على أقرب واحد.
//  - المختار في النص (100) بحد أصفر، والجانبيين يصغرون (80) ويبهتون بحد indigo500 — مع حركة الإصبع.
//  - يلف بدون نهاية (بعد السادس يجي الأول) مثل التصميم.
//  - الاختيار ينحفظ على طول، والضغط على جانبي يجيبه للنص.
//  - الضغط برّا البطاقة أو على ✕ يسكّرها.
//

import SwiftUI

struct AvatarPickerOverlay: View {
    let selected: Avatar
    let onSelect: (Avatar) -> Void
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// رقم العنصر اللي في النص حالياً (من القائمة المكررة)
    @State private var position: Int?

    private let avatars = Avatar.allCases
    /// نكرر الست كثير عشان يبان إنه يلف بدون نهاية، ونبدأ من النص
    private let repeats = 100
    /// ⚠︎ المقاسات من التصميم (ما لها توكن)
    private let centerSize: CGFloat = 100
    private let sideScale: CGFloat = 0.8
    /// المسافة بين مراكز الأفاتارات في التصميم = 112
    private var spacing: CGFloat { 112 - centerSize }

    private var itemCount: Int { avatars.count * repeats }
    private var selectedIndex: Int { avatars.firstIndex(of: selected) ?? 0 }
    private var animation: Animation? { reduceMotion ? nil : .spring(duration: 0.35) }

    private func avatar(at index: Int) -> Avatar { avatars[index % avatars.count] }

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
        .overlayCardBackground()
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
                OverlayCloseButton(label: Text("إغلاق", comment: "زر إغلاق نافذة اختيار الأفاتار"), action: onClose)
            }
        }
        .padding(.horizontal, SalisSpacing.md)
        .padding(.top, SalisSpacing.md)
    }

    // MARK: - الكاروسيل (سكرول حق iOS)

    private var carousel: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                LazyHStack(spacing: spacing) {
                    ForEach(0..<itemCount, id: \.self) { index in
                        avatarButton(at: index)
                            .id(index)
                    }
                }
                .scrollTargetLayout()
            }
            // هامش يخلي الأفاتار يوقف بالضبط في النص
            .contentMargins(.horizontal, (geo.size.width - centerSize) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $position, anchor: .center)
            .scrollIndicators(.hidden)
        }
        .frame(height: centerSize + SalisSpacing.xs)
        // نبدأ من نص القائمة المكررة عند الأفاتار المحفوظ
        .onAppear {
            position = (repeats / 2) * avatars.count + selectedIndex
        }
        // الإصبع وقّف على أفاتار → ينحفظ
        .onChange(of: position) { _, newValue in
            guard let newValue else { return }
            let newAvatar = avatar(at: newValue)
            if newAvatar != selected { onSelect(newAvatar) }
        }
        // ♿ VoiceOver: عنصر واحد يتغير بالسحب لفوق/تحت بدل ٦٠٠ عنصر مكرر
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("الشخصية", comment: "VoiceOver لكاروسيل اختيار الأفاتار"))
        .accessibilityValue(Text(selected.accessibilityName))
        .accessibilityHint(Text("اسحب لفوق أو لتحت لتغيير الشخصية", comment: "تلميح VoiceOver لتغيير الأفاتار"))
        .accessibilityAdjustableAction { direction in
            guard let current = position else { return }
            switch direction {
            case .increment: position = current + 1
            case .decrement: position = current - 1
            @unknown default: break
            }
        }
    }

    private func avatarButton(at index: Int) -> some View {
        let isCenter = index == position

        return Button {
            withAnimation(animation) { position = index }
        } label: {
            PlayerAvatar(avatar: avatar(at: index), size: centerSize)
                .overlay(
                    Circle().strokeBorder(
                        isCenter ? SalisColors.yellow500 : SalisColors.indigo500,
                        lineWidth: isCenter ? 3 : SalisBorder.selected // ⚠︎ حلقة المختار 3 من التصميم
                    )
                )
        }
        .buttonStyle(GroupTapStyle())
        // يكبر ويوضح وهو يقرب من النص — مع الإصبع
        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
            content
                .scaleEffect(phase.isIdentity ? 1 : sideScale)
                .opacity(phase.isIdentity ? 1 : 0.55)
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
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityHidden(true)
    }
}

// MARK: - نافذة «عدّل اسمك» (7-C)
// المنطق (الحد الأقصى، الحفظ) في ProfileViewModel

struct RenameOverlay: View {
    @Binding var name: String
    let canSave: Bool
    let onSave: () -> Void
    let onClose: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        ZStack {
            // الخلفية المعتمة — الضغط عليها يسكّر بدون حفظ
            SalisColors.glowBottom.opacity(0.45) // ⚠︎
                .ignoresSafeArea()
                .onTapGesture { onClose() }
                .accessibilityHidden(true)

            VStack {
                Spacer(minLength: 0)
                card
                    .padding(.horizontal, SalisSpacing.md)
                    .padding(.bottom, SalisSpacing.md)
            }
        }
        .onAppear { isFocused = true }
    }

    // MARK: - البطاقة

    private var card: some View {
        VStack(spacing: 0) {
            header

            Text("هذا الاسم يطلع في حسابك وللي يلعبون معك", comment: "شرح تحت عنوان نافذة تعديل الاسم (7-C)")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo200)
                .multilineTextAlignment(.center)
                .padding(.top, SalisSpacing.xs)

            nameField
                .padding(.top, SalisSpacing.lg)

            saveButton
                .padding(.top, SalisSpacing.lg)
        }
        .padding(SalisSpacing.lg)
        .overlayCardBackground()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var header: some View {
        ZStack {
            Text("عدّل اسمك", comment: "عنوان نافذة تعديل الاسم (7-C)")
                .font(SalisFont.subtitle)
                .foregroundStyle(SalisColors.indigo50)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Spacer()
                OverlayCloseButton(label: Text("إغلاق", comment: "زر إغلاق نافذة تعديل الاسم"), action: onClose)
            }
        }
    }

    // MARK: - خانة الاسم

    private var nameField: some View {
        HStack(spacing: SalisSpacing.xs) {
            TextField(text: $name, prompt: Text("اكتب اسمك", comment: "النص الباهت في خانة الاسم")
                .foregroundStyle(SalisColors.indigo300)) {
                Text("الاسم", comment: "اسم خانة الاسم لـ VoiceOver")
            }
            .font(SalisFont.button)
            .foregroundStyle(SalisColors.indigo50)
            // النص الباهت والكتابة يمين دايماً: نثبّت الخانة على اتجاه واحد ونحاذي يمين فعلياً
            // (قبل: النص الباهت يطلع يسار والكتابة يمين)
            .multilineTextAlignment(.trailing)
            .environment(\.layoutDirection, .leftToRight)
            .tint(SalisColors.yellow500) // لون المؤشر
            .focused($isFocused)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit { if canSave { onSave() } }

            if !name.isEmpty {
                Button {
                    name = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: SalisIcon.regular))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(SalisColors.navy800, SalisColors.indigo300)
                        .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(GroupTapStyle())
                .accessibilityLabel(Text("امسح الاسم", comment: "زر مسح الاسم في نافذة تعديل الاسم"))
            }
        }
        .padding(.leading, SalisSpacing.md)
        .padding(.trailing, SalisSpacing.xxs)
        .frame(height: SalisSize.primaryButtonHeight)
        .background(SalisColors.glowBottom.opacity(0.55), // ⚠︎
                    in: RoundedRectangle(cornerRadius: SalisRadius.button, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.button, style: .continuous)
                .strokeBorder(canSave ? SalisColors.yellow500 : SalisColors.coral400, lineWidth: SalisBorder.selected)
        )
    }

    // MARK: - زر الحفظ

    private var saveButton: some View {
        Button {
            onSave()
        } label: {
            Text("حفظ", comment: "زر حفظ الاسم")
                .font(SalisFont.button)
                .foregroundStyle(SalisColors.navy800.opacity(canSave ? 1 : 0.6))
                .frame(maxWidth: .infinity)
                .frame(height: SalisSize.secondaryButtonHeight)
                .background(SalisColors.yellow500.opacity(canSave ? 1 : 0.3), // ⚠︎ شفافية الحالة المعطلة
                            in: RoundedRectangle(cornerRadius: SalisRadius.button, style: .continuous))
        }
        .buttonStyle(GroupTapStyle())
        .disabled(!canSave)
    }
}

// MARK: - القطع المشتركة بين النافذتين

private struct OverlayCloseButton: View {
    let label: Text
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: SalisIcon.close, weight: .semibold))
                .foregroundStyle(SalisColors.indigo50)
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityLabel(label)
    }
}

private extension View {
    /// زجاج + تدرج بنفسجي + حد خفيف (⚠︎ الشفافيات ما لها توكن)
    func overlayCardBackground() -> some View {
        let shape = RoundedRectangle(cornerRadius: SalisRadius.sheet, style: .continuous)
        return self
            .background(
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(
                        shape
                            .fill(LinearGradient(colors: [SalisColors.glowTop, SalisColors.indigo500],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .opacity(0.85)
                    )
            )
            .overlay(
                shape.strokeBorder(SalisColors.indigo50.opacity(0.18), lineWidth: SalisBorder.regular)
            )
    }
}

#Preview {
    @Previewable @State var avatar: Avatar = .boyShemagh

    ZStack {
        ProfileBackground()
        AvatarPickerOverlay(selected: avatar, onSelect: { avatar = $0 }, onClose: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    
}
