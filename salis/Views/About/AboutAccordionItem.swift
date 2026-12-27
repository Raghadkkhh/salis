//
//  AboutAccordionItem.swift
//  salis
//
//  عنصر واحد في أكورديون «عن سلس»: رأس (رقم + عنوان + سهم) ومحتوى يظهر لما ينفتح.
//


import SwiftUI

struct AboutAccordionItem: View {
    let section: AboutSection
    let isOpen: Bool
    let onToggle: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    /// لون الرقم: كحلي على الأصفر لما يكون مفتوح، وبنفسجي (أصفر في الداكن) لما يكون مسكّر
    private var numberColor: Color {
        if colorScheme == .dark { return isOpen ? SalisColors.navy800 : SalisColors.yellow500 }
        return isOpen ? SalisColors.indigo50 : SalisColors.indigo500
    }

    /// خلفية القسم
    private var sectionFill: Color {
        if colorScheme == .dark { return isOpen ? SalisColors.glowTop : SalisColors.glowBottom }
        return isOpen ? SalisColors.navy700 : SalisColors.cardSurface
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if isOpen {
                content
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(sectionFill,
                    in: .rect(cornerRadius: SalisRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .strokeBorder(isOpen ? SalisColors.indigo300 : SalisColors.indigo200.opacity(0.15),
                              lineWidth: SalisBorder.regular)
        }
        .clipShape(.rect(cornerRadius: SalisRadius.card))
    }

    // MARK: - الرأس (الزر)

    private var header: some View {
        Button {
            onToggle()
        } label: {
            HStack(spacing: SalisSpacing.sm) {
                Text(section.number)
                    .font(SalisFont.button)
                    .foregroundStyle(numberColor)
                    .frame(width: 32, height: 32)
                    .background(isOpen ? SalisColors.yellow500 : SalisColors.glowTop,
                                in: .rect(cornerRadius: SalisRadius.badge))

                Text(section.title)
                    .font(SalisFont.body.weight(.semibold))
                    .foregroundStyle(SalisColors.indigo50)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.down")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(SalisColors.indigo200)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .padding(.horizontal, SalisSpacing.md)
            .frame(minHeight: SalisSize.primaryButtonHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(section.title))
        .accessibilityValue(isOpen
            ? Text("مفتوح", comment: "حالة قسم الأكورديون: مفتوح")
            : Text("مسكّر", comment: "حالة قسم الأكورديون: مسكّر"))
        .accessibilityHint(isOpen
            ? Text("اضغط مرتين للإغلاق", comment: "تلميح لإغلاق قسم في عن سلس")
            : Text("اضغط مرتين للفتح", comment: "تلميح لفتح قسم في عن سلس"))
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - المحتوى المفتوح

    private var content: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            ForEach(Array(section.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                paragraphText(paragraph, color: SalisColors.indigo100)
            }

            if let intro = section.intro {
                VStack(alignment: .leading, spacing: SalisSpacing.xs) {
                    paragraphText(intro, color: SalisColors.indigo200)

                    if !section.chips.isEmpty {
                        FlowLayout(spacing: SalisSpacing.xs) {
                            ForEach(Array(section.chips.enumerated()), id: \.offset) { _, chip in
                                StrategyChip(title: chip)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, SalisSpacing.md)
        .padding(.bottom, SalisSpacing.md)
    }

    private func paragraphText(_ text: LocalizedStringResource, color: Color) -> some View {
        Text(text)
            .font(SalisFont.secondary)
            .foregroundStyle(color)
            .lineSpacing(SalisSpacing.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - شريحة الاستراتيجية و FlowLayout

struct StrategyChip: View {
    let title: LocalizedStringResource
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: SalisSpacing.xs) {
            Circle()
                .fill(colorScheme == .dark ? SalisColors.yellow500 : SalisColors.yellow600)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)

            Text(title)
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(SalisColors.indigo50)
        }
        .padding(.horizontal, SalisSpacing.md)
        .frame(minHeight: 32)
        .background(colorScheme == .dark ? SalisColors.glowBottom.opacity(0.35) : SalisColors.cardSurface, in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(SalisColors.indigo200.opacity(0.35), lineWidth: SalisBorder.regular)
        }
    }
}

// MARK: - FlowLayout

/// يرصّ العناصر جنب بعض، ولما يخلص عرض السطر ينزل لسطر جديد.
/// يحترم اتجاه RTL تلقائياً (الـ Layout يشتغل بإحداثيات منطقية وSwiftUI يعكسها).
struct FlowLayout: Layout {
    var spacing: CGFloat = SalisSpacing.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    /// يقسم العناصر على سطور حسب العرض المتاح
    private func arrange(width maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > maxWidth, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

#Preview("مسكّر ومفتوح") {
    VStack(spacing: SalisSpacing.xs) {
        AboutAccordionItem(section: AboutSection.all[0], isOpen: false) { }
        AboutAccordionItem(section: AboutSection.all[1], isOpen: true) { }
    }
    .padding(SalisSpacing.screenMargin)
    .background(SalisColors.navy800)
    .environment(\.layoutDirection, .rightToLeft)
    
}
