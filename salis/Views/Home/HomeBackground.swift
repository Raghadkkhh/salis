//
//  HomeBackground.swift
//  salis
//
//  خلفية الصفحة الرئيسية: تدرج + ٣ بقع توهج ضبابية + تلّتين تحت.
//  القيم مأخوذة من HOME_SPEC.md على شاشة عرضها 393 (iPhone).
//

import SwiftUI

struct HomeBackground: View {
    /// التصميم مرسوم على عرض 393 نقطة، وكل شي يتكبر/يتصغر بنفس النسبة
    private let designWidth: CGFloat = 393

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / designWidth

            ZStack(alignment: .topLeading) {
                // ١) التدرج: GlowTop ← Navy800 (45%) ← GlowBottom
                LinearGradient(
                    stops: [
                        .init(color: SalisColors.glowTop, location: 0),
                        .init(color: SalisColors.navy800, location: 0.45),
                        .init(color: SalisColors.glowBottom, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // ٢) بقع التوهج
                glow(SalisColors.coral500, size: 280, opacity: 0.35, x: -120, y: 120, s: s)
                glow(SalisColors.indigo400, size: 320, opacity: 0.60,
                     x: designWidth - 320 + 160, y: 420, s: s)          // right: -160
                glow(SalisColors.yellow500, size: 200, opacity: 0.18, x: 40, y: 700, s: s)

                // ٣) التلّتين: navy800 ورا، و glowBottom قدام ويكمل لين تحت
                HillShape(leftY: 585, controlY: 590, rightY: 560, designWidth: designWidth, s: s)
                    .fill(SalisColors.navy800)
                HillShape(leftY: 612, controlY: 615, rightY: 600, designWidth: designWidth, s: s)
                    .fill(SalisColors.glowBottom)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .clipped()
        }
        // الإحداثيات (يسار/يمين) ثابتة حسب التصميم، ما تنقلب مع RTL
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        // خلفية للزينة بس — VoiceOver يتجاهلها
        .accessibilityHidden(true)
    }

    /// دائرة ملونة مضببة. x و y = مكان الزاوية العلوية اليسرى في التصميم
    private func glow(_ color: Color, size: CGFloat, opacity: Double,
                      x: CGFloat, y: CGFloat, s: CGFloat) -> some View {
        Circle()
            .fill(color.opacity(opacity))
            .frame(width: size * s, height: size * s)
            .blur(radius: size * s * 0.3)
            .offset(x: x * s, y: y * s)
    }
}

// MARK: - شكل التلّة

/// تلّة: حافتها العلوية منحنى من اليسار لليمين، وتعبّي لين أسفل الشاشة
private struct HillShape: Shape {
    let leftY: CGFloat
    let controlY: CGFloat
    let rightY: CGFloat
    let designWidth: CGFloat
    let s: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: leftY * s))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rightY * s),
            control: CGPoint(x: rect.maxX * 0.55, y: controlY * s)
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: 0, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Preview

#Preview("Light") {
    HomeBackground()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    HomeBackground()
        .preferredColorScheme(.dark)
}
