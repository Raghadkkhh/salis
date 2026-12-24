//
//  StrategyChip.swift
//  salis
//
//  شريحة استراتيجية واحدة (نقطة صفراء + النص)، و FlowLayout بسيط يلفّ الشرائح لسطر جديد.
//

import SwiftUI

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

#Preview {
    FlowLayout {
        ForEach(Array((AboutSection.all[1].chips).enumerated()), id: \.offset) { _, chip in
            StrategyChip(title: chip)
        }
    }
    .padding(SalisSpacing.screenMargin)
    .frame(width: 353)
    .background(SalisColors.glowTop)
    .environment(\.layoutDirection, .rightToLeft)
    
}
