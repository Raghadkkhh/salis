//
//  RenameOverlay.swift
//  salis
//
//  نافذة «عدّل اسمك» (7-C): بطاقة زجاجية فوق الكيبورد.
//  طبقة View في MVVM — المنطق (الحد الأقصى، الحفظ) في ProfileViewModel.
//
//  - خانة الاسم (56) بحد أصفر، وتصير برتقالية (coral400) لو فاضية.
//  - زر ⓧ يمسح الاسم، وزر «حفظ» (44) يتعطّل لو الخانة فاضية.
//  - «تم» في الكيبورد يحفظ. الضغط برّا البطاقة أو ✕ يسكّر بدون حفظ.
//  - الكيبورد حق النظام، والبطاقة ترتفع فوقه لحالها.
//

import SwiftUI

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
        .background(
            RoundedRectangle(cornerRadius: SalisRadius.sheet, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    // نفس تدرج نافذة «اختر شخصيتك» (⚠︎ الشفافية ما لها توكن)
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
            Text("عدّل اسمك", comment: "عنوان نافذة تعديل الاسم (7-C)")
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
                .accessibilityLabel(Text("إغلاق", comment: "زر إغلاق نافذة تعديل الاسم"))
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
            .multilineTextAlignment(.leading) // في RTL = يمين، حتى لو الخانة فاضية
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
                .buttonStyle(.plain)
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
        .buttonStyle(.plain)
        .disabled(!canSave)
    }
}

// MARK: - Previews

#Preview("7-C · عدّل اسمك") {
    @Previewable @State var name = "محمد"
    ZStack {
        ProfileBackground()
        RenameOverlay(name: $name, canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty,
                      onSave: {}, onClose: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}

#Preview("7-C · الخانة فاضية") {
    @Previewable @State var name = ""
    ZStack {
        ProfileBackground()
        RenameOverlay(name: $name, canSave: false, onSave: {}, onClose: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
