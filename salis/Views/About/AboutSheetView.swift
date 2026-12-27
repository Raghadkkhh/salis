//
//  AboutSheetView.swift
//  salis
//
//  شيت «عن سلس» كامل (6-A · 6-B · 6-C): الرأس ← التنبيه ← الأكورديون ← التذييل.
//  ينفتح من زر ⓘ في الهوم، وينسكّر بـ ✕ أو بالسحب لتحت أو بالضغط برّا.
//

import SwiftUI

struct AboutSheetView: View {
    @State private var viewModel: AboutViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: AboutViewModel = AboutViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    AboutHeader { dismiss() }
                        .padding(.top, SalisSpacing.md)

                    AboutDisclaimerCard()
                        .padding(.top, SalisSpacing.md)

                    VStack(spacing: SalisSpacing.xs) {
                        ForEach(viewModel.sections) { section in
                            AboutAccordionItem(
                                section: section,
                                isOpen: viewModel.isOpen(section.id)
                            ) {
                                // مع Reduce Motion: يتغير فوراً بدون حركة
                                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                                    viewModel.toggle(section.id)
                                }
                            }
                        }
                    }
                    .padding(.top, SalisSpacing.md)

                    Spacer(minLength: SalisSpacing.xl)

                    Text("الإصدار ١٫٠ · © ٢٠٢٦ سلس. جميع الحقوق محفوظة.",
                         comment: "تذييل شيت عن سلس: رقم الإصدار والحقوق")
                        .font(SalisFont.caption)
                        .foregroundStyle(SalisColors.indigo200)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.top, SalisSpacing.xs)
                .padding(.horizontal, SalisSpacing.screenMargin)
                .padding(.bottom, SalisSpacing.xxl)
                // يملأ ارتفاع الشيت عشان التذييل ينزل تحت
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .background(alignment: .top) { background }
        .environment(\.layoutDirection, .rightToLeft)
        
    }

    /// تدرج navy700 → navy800 (من ٠٪ إلى ٤٥٪) مع حد علوي خفيف
    private var background: some View {
        LinearGradient(
            stops: [
                .init(color: colorScheme == .dark ? SalisColors.navy700 : SalisColors.welcomeTop, location: 0),
                .init(color: colorScheme == .dark ? SalisColors.navy800 : SalisColors.black, location: 0.45)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .overlay(alignment: .top) {
            UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet, topTrailingRadius: SalisRadius.sheet)
                .strokeBorder(SalisColors.indigo200.opacity(0.3), lineWidth: SalisBorder.regular)
                .mask(alignment: .top) {
                    Rectangle().frame(height: SalisRadius.sheet * 2)
                }
        }
        .ignoresSafeArea()
    }
}

// MARK: - رأس الشيت: اللوقو والعنوان وزر الإغلاق

struct AboutHeader: View {
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: SalisSpacing.sm) {
            // لوقو سلس — زخرفي هنا (العنوان جنبه يكفي)، فمخفي عن VoiceOver
            SalisLogo(size: 48)
                .accessibilityHidden(true)

            Text("عن سلس", comment: "عنوان شيت عن سلس")
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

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
            .buttonStyle(GroupTapStyle())
            .accessibilityLabel(Text("إغلاق", comment: "زر إغلاق شيت عن سلس"))
        }
    }
}

// MARK: - بطاقة التنبيه

struct AboutDisclaimerCard: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(alignment: .top, spacing: SalisSpacing.xs) {
            Image("disclaimer-shield")
                .resizable()
                .scaledToFit()
                .frame(width: SalisIcon.regular, height: SalisIcon.regular)
                .foregroundStyle(colorScheme == .dark ? SalisColors.yellow500 : Color(red: 194/255, green: 122/255, blue: 0))

            Text("سلس تطبيق مساند للتدريب والتواصل، ولا يُغني عن التقييم أو العلاج مع أخصائي التخاطب.",
                 comment: "تنبيه في شيت عن سلس: التطبيق لا يغني عن الأخصائي")
                .font(SalisFont.secondary)
                .foregroundStyle(colorScheme == .dark ? SalisColors.yellow100 : Color(red: 92/255, green: 59/255, blue: 0))
                .lineSpacing(SalisSpacing.xs)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(SalisSpacing.cardPadding)
        .background(colorScheme == .dark ? SalisColors.yellow500.opacity(0.08) : SalisColors.yellow100, in: .rect(cornerRadius: SalisRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .strokeBorder(SalisColors.yellow500.opacity(0.35), lineWidth: SalisBorder.regular)
        }
        // تُقرأ كعنصر واحد
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews (الحالات الثلاث كشيت فوق الهوم)

private struct AboutSheetPreview: View {
    let openSection: Int?

    var body: some View {
        Color.clear
            .sheet(isPresented: .constant(true)) {
                AboutSheetView(viewModel: AboutViewModel(openSection: openSection))
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(SalisRadius.sheet)
            }
            .background(HomeBackground())
           
    }
}

#Preview("6-A · عن سلس") { AboutSheetPreview(openSection: 0) }
#Preview("6-B · الاستراتيجيات") { AboutSheetPreview(openSection: 1) }
#Preview("6-C · الأساس العلمي") { AboutSheetPreview(openSection: 2) }
