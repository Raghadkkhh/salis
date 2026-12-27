//
//  SalisLogo.swift
//  سلس — شعار التطبيق (النسخة رقم ١)
//
//  ملف واحد كامل يرسم الشعار بالكود (فيكتور، يكبر ويصغر بدون ما تخرب الجودة).
//  المكان: salis/Views/Components/SalisLogo.swift
//
//  الاستخدام:
//      SalisLogo()                       // ١٢٨ نقطة مع الخلفية
//      SalisLogo(size: 48)               // في هيدر «عن سلس»
//      SalisLogo(size: 170, style: .mark) // الموجة والتشكيل بس، بدون المربع
//
//  الرسمة مبنية على مساحة 128×128، وكل المقاسات تتناسب مع `size`.
//  الألوان من توكنز المشروع: glowTop → navy800 للخلفية، yellow500 للخطوط.
//

import SwiftUI

// MARK: - Logo view

struct SalisLogo: View {
    enum Style {
        /// المربع المتدرج + الموجة + التشكيل (أيقونة التطبيق)
        case full
        /// الموجة + التشكيل بس، بخلفية شفافة
        case mark
    }

    var size: CGFloat = 128
    var style: Style = .full
    @Environment(\.colorScheme) private var colorScheme

    /// نسبة كل مقاس لمساحة الرسم الأصلية (128).
    private var unit: CGFloat { size / 128 }

    var body: some View {
        ZStack {
            if style == .full {
                RoundedRectangle(cornerRadius: 28.75 * unit, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: colorScheme == .dark
                                ? [SalisColors.glowTop, SalisColors.navy800]
                                : [SalisColors.indigo500, SalisColors.indigo500],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }

            SalisLogoWave()
                .stroke(SalisColors.yellow500, style: stroke(1.94))

            SalisLogoDiacritics()
                .stroke(SalisColors.yellow500, style: stroke(1.55))

            SalisLogoSukun()
                .stroke(SalisColors.yellow500, style: stroke(1.12))
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringResource(
            "logo.accessibility",
            defaultValue: "شعار سلس",
            comment: "وصف شعار التطبيق لـ VoiceOver"
        )))
        .accessibilityAddTraits(.isImage)
    }

    private func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width * unit, lineCap: .round, lineJoin: .round)
    }
}

// MARK: - Shapes (مساحة 128×128)

/// يحوّل نقطة من مساحة 128 لمقاس الإطار الفعلي (ويوسّطها لو الإطار مو مربع).
private func logoPoint(in rect: CGRect) -> (CGFloat, CGFloat) -> CGPoint {
    let side = min(rect.width, rect.height)
    let scale = side / 128
    let originX = rect.minX + (rect.width - side) / 2
    let originY = rect.minY + (rect.height - side) / 2
    return { x, y in CGPoint(x: originX + x * scale, y: originY + y * scale) }
}

/// الموجة الصوتية اللي تكتب «سلس».
struct SalisLogoWave: Shape {
    func path(in rect: CGRect) -> Path {
        let pt = logoPoint(in: rect)
        var p = Path()
        p.move(to: pt(0.97, 71.47))
        p.addCurve(to: pt(2.09, 71.42), control1: pt(1.39, 71.44), control2: pt(1.73, 71.42))
        p.addCurve(to: pt(3.22, 71.38), control1: pt(2.91, 71.38), control2: pt(2.84, 71.4))
        p.addCurve(to: pt(4.33, 71.38), control1: pt(3.58, 71.37), control2: pt(3.95, 71.38))
        p.addCurve(to: pt(5.44, 71.38), control1: pt(4.7, 71.38), control2: pt(5.08, 71.38))
        p.addCurve(to: pt(6.56, 71.38), control1: pt(5.81, 71.38), control2: pt(6.19, 71.38))
        p.addCurve(to: pt(7.67, 71.38), control1: pt(6.94, 71.38), control2: pt(7.31, 71.38))
        p.addCurve(to: pt(8.8, 71.38), control1: pt(8.05, 71.38), control2: pt(8.42, 71.38))
        p.addCurve(to: pt(9.91, 71.38), control1: pt(9.17, 71.38), control2: pt(9.53, 71.38))
        p.addCurve(to: pt(11.03, 71.38), control1: pt(10.28, 71.38), control2: pt(10.66, 71.38))
        p.addCurve(to: pt(12.14, 71.38), control1: pt(11.4, 71.38), control2: pt(11.77, 71.38))
        p.addCurve(to: pt(13.26, 71.38), control1: pt(12.51, 71.38), control2: pt(12.89, 71.38))
        p.addCurve(to: pt(14.37, 71.38), control1: pt(13.62, 71.38), control2: pt(14, 71.38))
        p.addCurve(to: pt(15.48, 71.38), control1: pt(14.75, 71.38), control2: pt(15.12, 71.38))
        p.addCurve(to: pt(16.61, 71.38), control1: pt(15.86, 71.38), control2: pt(16.23, 71.38))
        p.addCurve(to: pt(17.72, 71.38), control1: pt(16.98, 71.38), control2: pt(17.36, 71.38))
        p.addCurve(to: pt(18.84, 71.38), control1: pt(18.09, 71.38), control2: pt(18.47, 71.38))
        p.addCurve(to: pt(19.95, 71.38), control1: pt(19.22, 71.38), control2: pt(19.58, 71.38))
        p.addCurve(to: pt(21.07, 71.38), control1: pt(20.33, 71.38), control2: pt(20.7, 71.38))
        p.addCurve(to: pt(22.18, 71.38), control1: pt(21.45, 71.38), control2: pt(21.81, 71.38))
        p.addCurve(to: pt(23.31, 71.38), control1: pt(22.56, 71.38), control2: pt(22.93, 71.38))
        p.addCurve(to: pt(24.42, 71.38), control1: pt(23.67, 71.38), control2: pt(24.04, 71.38))
        p.addCurve(to: pt(25.54, 71.38), control1: pt(24.79, 71.38), control2: pt(25.17, 71.38))
        p.addCurve(to: pt(26.65, 71.38), control1: pt(25.9, 71.38), control2: pt(26.28, 71.38))
        p.addCurve(to: pt(27.76, 71.38), control1: pt(27.03, 71.38), control2: pt(27.4, 71.38))
        p.addCurve(to: pt(28.89, 71.38), control1: pt(28.14, 71.38), control2: pt(28.51, 71.38))
        p.addCurve(to: pt(30, 71.38), control1: pt(29.26, 71.38), control2: pt(29.62, 71.38))
        p.addCurve(to: pt(31.12, 71.38), control1: pt(30.37, 71.38), control2: pt(30.74, 71.38))
        p.addCurve(to: pt(32.23, 71.38), control1: pt(31.49, 71.38), control2: pt(31.85, 71.38))
        p.addCurve(to: pt(33.35, 71.38), control1: pt(32.6, 71.38), control2: pt(32.98, 71.38))
        p.addCurve(to: pt(34.46, 71.38), control1: pt(33.71, 71.38), control2: pt(34.09, 71.38))
        p.addCurve(to: pt(35.59, 71.38), control1: pt(34.84, 71.38), control2: pt(35.21, 71.38))
        p.addCurve(to: pt(36.7, 71.38), control1: pt(35.95, 71.38), control2: pt(36.32, 71.38))
        p.addCurve(to: pt(37.81, 71.38), control1: pt(37.07, 71.38), control2: pt(37.45, 71.38))
        p.addCurve(to: pt(38.93, 71.38), control1: pt(38.18, 71.38), control2: pt(38.56, 71.36))
        p.addCurve(to: pt(40.03, 71.59), control1: pt(39.29, 71.42), control2: pt(39.68, 71.47))
        p.addCurve(to: pt(40.97, 72.15), control1: pt(40.36, 71.72), control2: pt(40.71, 71.9))
        p.addCurve(to: pt(41.54, 73.1), control1: pt(41.22, 72.4), control2: pt(41.37, 72.77))
        p.addCurve(to: pt(41.94, 74.14), control1: pt(41.7, 73.44), control2: pt(41.8, 73.78))
        p.addCurve(to: pt(42.32, 75.18), control1: pt(42.07, 74.49), control2: pt(42.19, 74.84))
        p.addCurve(to: pt(42.69, 76.24), control1: pt(42.44, 75.55), control2: pt(42.56, 75.89))
        p.addCurve(to: pt(43.08, 77.28), control1: pt(42.81, 76.59), control2: pt(42.94, 76.93))
        p.addCurve(to: pt(43.51, 78.32), control1: pt(43.22, 77.63), control2: pt(43.37, 77.96))
        p.addCurve(to: pt(43.97, 79.37), control1: pt(43.66, 78.67), control2: pt(43.79, 79.01))
        p.addCurve(to: pt(44.56, 80.44), control1: pt(44.13, 79.74), control2: pt(44.29, 80.18))
        p.addCurve(to: pt(45.59, 80.91), control1: pt(44.83, 80.69), control2: pt(45.24, 80.93))
        p.addCurve(to: pt(46.6, 80.41), control1: pt(45.94, 80.91), control2: pt(46.35, 80.69))
        p.addCurve(to: pt(47.1, 79.29), control1: pt(46.85, 80.15), control2: pt(46.96, 79.67))
        p.addCurve(to: pt(47.42, 78.2), control1: pt(47.23, 78.92), control2: pt(47.31, 78.56))
        p.addCurve(to: pt(47.7, 77.11), control1: pt(47.52, 77.82), control2: pt(47.62, 77.47))
        p.addCurve(to: pt(47.93, 76.03), control1: pt(47.8, 76.75), control2: pt(47.86, 76.39))
        p.addCurve(to: pt(48.13, 74.93), control1: pt(48, 75.66), control2: pt(48.07, 75.3))
        p.addCurve(to: pt(48.31, 73.84), control1: pt(48.2, 74.57), control2: pt(48.24, 74.2))
        p.addCurve(to: pt(48.48, 72.74), control1: pt(48.36, 73.48), control2: pt(48.41, 73.1))
        p.addCurve(to: pt(48.7, 71.65), control1: pt(48.54, 72.38), control2: pt(48.63, 72.02))
        p.addCurve(to: pt(48.85, 70.54), control1: pt(48.75, 71.29), control2: pt(48.79, 70.93))
        p.addCurve(to: pt(49.06, 69.34), control1: pt(48.91, 70.16), control2: pt(48.96, 69.77))
        p.addCurve(to: pt(49.42, 67.96), control1: pt(49.15, 68.91), control2: pt(49.2, 68.3))
        p.addCurve(to: pt(50.38, 67.35), control1: pt(49.64, 67.62), control2: pt(50.08, 67.28))
        p.addCurve(to: pt(51.18, 68.33), control1: pt(50.67, 67.4), control2: pt(50.94, 67.96))
        p.addCurve(to: pt(51.79, 69.59), control1: pt(51.42, 68.71), control2: pt(51.57, 69.22))
        p.addCurve(to: pt(52.48, 70.58), control1: pt(52, 69.97), control2: pt(52.21, 70.3))
        p.addCurve(to: pt(53.41, 71.24), control1: pt(52.75, 70.84), control2: pt(53.08, 71.05))
        p.addCurve(to: pt(54.45, 71.7), control1: pt(53.73, 71.42), control2: pt(54.09, 71.59))
        p.addCurve(to: pt(55.55, 71.94), control1: pt(54.82, 71.83), control2: pt(55.19, 71.92))
        p.addCurve(to: pt(56.66, 71.77), control1: pt(55.93, 71.95), control2: pt(56.3, 71.87))
        p.addCurve(to: pt(57.74, 71.37), control1: pt(57.02, 71.67), control2: pt(57.41, 71.55))
        p.addCurve(to: pt(58.69, 70.73), control1: pt(58.08, 71.2), control2: pt(58.39, 70.98))
        p.addCurve(to: pt(59.45, 69.9), control1: pt(58.96, 70.5), control2: pt(59.23, 70.23))
        p.addCurve(to: pt(59.98, 68.71), control1: pt(59.66, 69.55), control2: pt(59.77, 69.11))
        p.addCurve(to: pt(60.68, 67.51), control1: pt(60.18, 68.3), control2: pt(60.39, 67.69))
        p.addCurve(to: pt(61.74, 67.62), control1: pt(60.98, 67.33), control2: pt(61.46, 67.39))
        p.addCurve(to: pt(62.31, 68.93), control1: pt(62, 67.86), control2: pt(62.11, 68.51))
        p.addCurve(to: pt(62.86, 70.11), control1: pt(62.49, 69.34), control2: pt(62.64, 69.76))
        p.addCurve(to: pt(63.65, 70.98), control1: pt(63.1, 70.44), control2: pt(63.36, 70.73))
        p.addCurve(to: pt(64.64, 71.58), control1: pt(63.96, 71.22), control2: pt(64.29, 71.44))
        p.addCurve(to: pt(65.75, 71.8), control1: pt(64.99, 71.72), control2: pt(65.39, 71.83))
        p.addCurve(to: pt(66.82, 71.41), control1: pt(66.11, 71.77), control2: pt(66.5, 71.62))
        p.addCurve(to: pt(67.69, 70.59), control1: pt(67.14, 71.22), control2: pt(67.44, 70.91))
        p.addCurve(to: pt(68.31, 69.54), control1: pt(67.94, 70.29), control2: pt(68.12, 69.93))
        p.addCurve(to: pt(68.83, 68.21), control1: pt(68.5, 69.14), control2: pt(68.61, 68.59))
        p.addCurve(to: pt(69.61, 67.22), control1: pt(69.04, 67.82), control2: pt(69.31, 67.28))
        p.addCurve(to: pt(70.59, 67.87), control1: pt(69.9, 67.17), control2: pt(70.34, 67.54))
        p.addCurve(to: pt(71.08, 69.19), control1: pt(70.83, 68.21), control2: pt(70.9, 68.8))
        p.addCurve(to: pt(71.64, 70.26), control1: pt(71.26, 69.59), control2: pt(71.42, 69.94))
        p.addCurve(to: pt(72.41, 71.09), control1: pt(71.87, 70.58), control2: pt(72.13, 70.83))
        p.addCurve(to: pt(73.28, 71.77), control1: pt(72.67, 71.34), control2: pt(72.96, 71.58))
        p.addCurve(to: pt(74.29, 72.28), control1: pt(73.6, 71.98), control2: pt(73.95, 72.15))
        p.addCurve(to: pt(75.38, 72.63), control1: pt(74.64, 72.42), control2: pt(75.02, 72.55))
        p.addCurve(to: pt(76.49, 72.77), control1: pt(75.75, 72.71), control2: pt(76.13, 72.8))
        p.addCurve(to: pt(77.58, 72.48), control1: pt(76.86, 72.74), control2: pt(77.22, 72.6))
        p.addCurve(to: pt(78.65, 72.02), control1: pt(77.94, 72.35), control2: pt(78.32, 72.22))
        p.addCurve(to: pt(79.54, 71.33), control1: pt(78.97, 71.83), control2: pt(79.3, 71.61))
        p.addCurve(to: pt(80.11, 70.37), control1: pt(79.79, 71.05), control2: pt(79.95, 70.7))
        p.addCurve(to: pt(80.48, 69.32), control1: pt(80.26, 70.04), control2: pt(80.38, 69.68))
        p.addCurve(to: pt(80.65, 68.22), control1: pt(80.57, 68.97), control2: pt(80.61, 68.59))
        p.addCurve(to: pt(80.75, 67.12), control1: pt(80.69, 67.86), control2: pt(80.7, 67.48))
        p.addCurve(to: pt(80.88, 66.01), control1: pt(80.79, 66.75), control2: pt(80.86, 66.39))
        p.addCurve(to: pt(80.88, 64.9), control1: pt(80.91, 65.65), control2: pt(80.88, 65.28))
        p.addCurve(to: pt(80.88, 63.79), control1: pt(80.88, 64.53), control2: pt(80.87, 64.15))
        p.addCurve(to: pt(81, 62.68), control1: pt(80.9, 63.42), control2: pt(80.98, 63.06))
        p.addCurve(to: pt(81.02, 61.57), control1: pt(81.02, 62.32), control2: pt(81.02, 61.95))
        p.addCurve(to: pt(81.02, 60.45), control1: pt(81.02, 61.2), control2: pt(81, 60.83))
        p.addCurve(to: pt(81.16, 59.35), control1: pt(81.05, 60.09), control2: pt(81.13, 59.73))
        p.addCurve(to: pt(81.16, 58.24), control1: pt(81.19, 58.98), control2: pt(81.16, 58.61))
        p.addCurve(to: pt(81.16, 57.12), control1: pt(81.16, 57.87), control2: pt(81.13, 57.5))
        p.addCurve(to: pt(81.3, 56.02), control1: pt(81.19, 56.76), control2: pt(81.26, 56.39))
        p.addCurve(to: pt(81.44, 54.91), control1: pt(81.34, 55.65), control2: pt(81.4, 55.29))
        p.addCurve(to: pt(81.51, 53.78), control1: pt(81.47, 54.54), control2: pt(81.45, 54.18))
        p.addCurve(to: pt(81.79, 52.49), control1: pt(81.58, 53.36), control2: pt(81.63, 52.9))
        p.addCurve(to: pt(82.37, 51.22), control1: pt(81.92, 52.06), control2: pt(82.09, 51.42))
        p.addCurve(to: pt(83.42, 51.27), control1: pt(82.65, 51.02), control2: pt(83.15, 51.04))
        p.addCurve(to: pt(84.02, 52.51), control1: pt(83.7, 51.47), control2: pt(83.88, 52.08))
        p.addCurve(to: pt(84.26, 53.82), control1: pt(84.16, 52.94), control2: pt(84.17, 53.42))
        p.addCurve(to: pt(84.46, 54.94), control1: pt(84.33, 54.22), control2: pt(84.39, 54.58))
        p.addCurve(to: pt(84.63, 56.05), control1: pt(84.53, 55.32), control2: pt(84.57, 55.68))
        p.addCurve(to: pt(84.77, 57.15), control1: pt(84.69, 56.41), control2: pt(84.73, 56.77))
        p.addCurve(to: pt(84.91, 58.24), control1: pt(84.81, 57.51), control2: pt(84.85, 57.88))
        p.addCurve(to: pt(85.07, 59.34), control1: pt(84.96, 58.62), control2: pt(85.02, 58.98))
        p.addCurve(to: pt(85.19, 60.45), control1: pt(85.12, 59.72), control2: pt(85.14, 60.08))
        p.addCurve(to: pt(85.32, 61.55), control1: pt(85.23, 60.81), control2: pt(85.28, 61.19))
        p.addCurve(to: pt(85.46, 62.64), control1: pt(85.37, 61.92), control2: pt(85.42, 62.28))
        p.addCurve(to: pt(85.59, 63.75), control1: pt(85.5, 63.02), control2: pt(85.55, 63.38))
        p.addCurve(to: pt(85.68, 64.85), control1: pt(85.63, 64.11), control2: pt(85.66, 64.49))
        p.addCurve(to: pt(85.75, 65.96), control1: pt(85.71, 65.22), control2: pt(85.71, 65.6))
        p.addCurve(to: pt(85.92, 67.05), control1: pt(85.8, 66.33), control2: pt(85.87, 66.69))
        p.addCurve(to: pt(86.1, 68.15), control1: pt(85.98, 67.43), control2: pt(86.02, 67.79))
        p.addCurve(to: pt(86.36, 69.23), control1: pt(86.17, 68.51), control2: pt(86.25, 68.89))
        p.addCurve(to: pt(86.79, 70.27), control1: pt(86.48, 69.59), control2: pt(86.6, 69.95))
        p.addCurve(to: pt(87.56, 71.16), control1: pt(86.99, 70.59), control2: pt(87.25, 70.94))
        p.addCurve(to: pt(88.6, 71.66), control1: pt(87.85, 71.4), control2: pt(88.24, 71.56))
        p.addCurve(to: pt(89.71, 71.77), control1: pt(88.96, 71.77), control2: pt(89.33, 71.8))
        p.addCurve(to: pt(90.8, 71.44), control1: pt(90.07, 71.73), control2: pt(90.44, 71.62))
        p.addCurve(to: pt(91.82, 70.7), control1: pt(91.15, 71.27), control2: pt(91.5, 70.99))
        p.addCurve(to: pt(92.73, 69.69), control1: pt(92.14, 70.41), control2: pt(92.4, 69.84))
        p.addCurve(to: pt(93.77, 69.77), control1: pt(93.07, 69.54), control2: pt(93.45, 69.57))
        p.addCurve(to: pt(94.65, 70.93), control1: pt(94.09, 69.98), control2: pt(94.33, 70.59))
        p.addCurve(to: pt(95.66, 71.73), control1: pt(94.97, 71.24), control2: pt(95.31, 71.56))
        p.addCurve(to: pt(96.76, 71.87), control1: pt(96.02, 71.88), control2: pt(96.4, 71.94))
        p.addCurve(to: pt(97.81, 71.34), control1: pt(97.12, 71.81), control2: pt(97.48, 71.58))
        p.addCurve(to: pt(98.75, 70.45), control1: pt(98.14, 71.11), control2: pt(98.46, 70.8))
        p.addCurve(to: pt(99.54, 69.32), control1: pt(99.05, 70.12), control2: pt(99.24, 69.45))
        p.addCurve(to: pt(100.54, 69.58), control1: pt(99.84, 69.16), control2: pt(100.22, 69.36))
        p.addCurve(to: pt(101.43, 70.61), control1: pt(100.85, 69.79), control2: pt(101.1, 70.34))
        p.addCurve(to: pt(102.49, 71.17), control1: pt(101.75, 70.87), control2: pt(102.13, 71.05))
        p.addCurve(to: pt(103.58, 71.38), control1: pt(102.85, 71.3), control2: pt(103.21, 71.34))
        p.addCurve(to: pt(104.71, 71.38), control1: pt(103.96, 71.41), control2: pt(104.33, 71.38))
        p.addCurve(to: pt(105.82, 71.38), control1: pt(105.07, 71.38), control2: pt(105.44, 71.38))
        p.addCurve(to: pt(106.93, 71.38), control1: pt(106.19, 71.38), control2: pt(106.56, 71.38))
        p.addCurve(to: pt(108.05, 71.38), control1: pt(107.3, 71.38), control2: pt(107.67, 71.38))
        p.addCurve(to: pt(109.16, 71.38), control1: pt(108.42, 71.38), control2: pt(108.8, 71.38))
        p.addCurve(to: pt(110.28, 71.38), control1: pt(109.53, 71.38), control2: pt(109.91, 71.38))
        p.addCurve(to: pt(111.39, 71.38), control1: pt(110.66, 71.38), control2: pt(111.02, 71.38))
        p.addCurve(to: pt(112.52, 71.38), control1: pt(111.77, 71.38), control2: pt(112.14, 71.38))
        p.addCurve(to: pt(113.63, 71.38), control1: pt(112.88, 71.38), control2: pt(113.25, 71.38))
        p.addCurve(to: pt(114.75, 71.38), control1: pt(114, 71.38), control2: pt(114.38, 71.38))
        p.addCurve(to: pt(115.86, 71.38), control1: pt(115.11, 71.38), control2: pt(115.49, 71.38))
        p.addCurve(to: pt(116.97, 71.38), control1: pt(116.23, 71.38), control2: pt(116.61, 71.38))
        p.addCurve(to: pt(118.09, 71.38), control1: pt(117.34, 71.38), control2: pt(117.72, 71.38))
        p.addCurve(to: pt(119.2, 71.38), control1: pt(118.47, 71.38), control2: pt(118.84, 71.38))
        p.addCurve(to: pt(120.33, 71.38), control1: pt(119.58, 71.38), control2: pt(119.95, 71.38))
        p.addCurve(to: pt(121.44, 71.38), control1: pt(120.7, 71.38), control2: pt(121.06, 71.38))
        p.addCurve(to: pt(122.56, 71.38), control1: pt(121.81, 71.38), control2: pt(122.19, 71.38))
        p.addCurve(to: pt(123.67, 71.38), control1: pt(122.94, 71.38), control2: pt(123.3, 71.38))
        p.addCurve(to: pt(124.8, 71.38), control1: pt(124.05, 71.38), control2: pt(124.42, 71.38))
        p.addCurve(to: pt(125.91, 71.38), control1: pt(125.16, 71.38), control2: pt(125.53, 71.38))
        p.addCurve(to: pt(127.03, 71.38), control1: pt(126.28, 71.38), control2: pt(126.83, 71.38))
        return p
    }
}

/// الكسرة (تحت) والفتحة (فوق).
struct SalisLogoDiacritics: Shape {
    func path(in rect: CGRect) -> Path {
        let pt = logoPoint(in: rect)
        var p = Path()
        // الكسرة
        p.move(to: pt(75.38, 90.23))
        p.addCurve(to: pt(77.48, 89.41), control1: pt(75.74, 90.09), control2: pt(76.77, 89.67))
        p.addCurve(to: pt(79.57, 88.64), control1: pt(78.18, 89.14), control2: pt(78.87, 88.9))
        p.addCurve(to: pt(81.67, 87.86), control1: pt(80.28, 88.37), control2: pt(80.83, 88.16))
        p.addCurve(to: pt(84.62, 86.77), control1: pt(82.51, 87.55), control2: pt(84.13, 86.95))
        // الفتحة
        p.move(to: pt(98.38, 48.23))
        p.addCurve(to: pt(100.48, 47.41), control1: pt(98.74, 48.09), control2: pt(99.77, 47.67))
        p.addCurve(to: pt(102.57, 46.64), control1: pt(101.18, 47.14), control2: pt(101.87, 46.9))
        p.addCurve(to: pt(104.67, 45.86), control1: pt(103.28, 46.37), control2: pt(103.83, 46.16))
        p.addCurve(to: pt(107.62, 44.77), control1: pt(105.51, 45.55), control2: pt(107.13, 44.95))
        return p
    }
}

/// السكون.
struct SalisLogoSukun: Shape {
    func path(in rect: CGRect) -> Path {
        let pt = logoPoint(in: rect)
        var p = Path()
        p.move(to: pt(58.23, 48.18))
        p.addCurve(to: pt(55.5, 45.62), control1: pt(58.28, 46.67), control2: pt(57.03, 45.58))
        p.addCurve(to: pt(52.76, 48.54), control1: pt(53.88, 45.66), control2: pt(52.72, 46.88))
        p.addCurve(to: pt(55.58, 51.2), control1: pt(52.8, 50.08), control2: pt(54.02, 51.24))
        p.addCurve(to: pt(58.24, 48.63), control1: pt(57.08, 51.16), control2: pt(58.2, 49.98))
        p.addCurve(to: pt(57.81, 47.32), control1: pt(58.27, 48.15), control2: pt(58.12, 47.67))
        return p
    }
}

// MARK: - Previews

#Preview("الشعار · أحجام") {
    HStack(spacing: SalisSpacing.xl) {
        SalisLogo(size: 48)
        SalisLogo(size: 128)
        SalisLogo(size: 200)
    }
    .padding(SalisSpacing.xl)
    .background(SalisColors.navy800)
}

#Preview("الشعار · بدون خلفية") {
    SalisLogo(size: 240, style: .mark)
        .padding(SalisSpacing.xl)
        .background(SalisColors.navy800)
}
