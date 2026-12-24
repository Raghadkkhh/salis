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
