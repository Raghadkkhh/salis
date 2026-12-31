// salis/Views/Splash/SalisSplashView.swift
// سلس — انميشن شاشة البداية: خط بنفسجي ← خط أصفر ← موجات صوت ← شعار «سلس» ← الكلام يطلع من فوق لتحت
// ما فيها زر: بعد ما يخلص الانميشن تنتقل للهوم تلقائياً (onFinish)
// ملف واحد كامل. انسخيه في مشروعك واستخدمي: SalisSplashView()

import SwiftUI

struct SalisSplashView: View {
    /// true = يعيد الانميشن على طول (للتجربة). false = يشتغل مرة وحدة ويوقف على الشعار.
    var loops: Bool = false
    /// يتنادى تلقائياً بعد ما يخلص الانميشن ويثبت الكلام شوي (ما فيه زر)
    var onFinish: () -> Void = {}

    @State private var startDate = Date()
    /// يصير true لما يخلص الانميشن، عشان نوقف التحديث ونوفر البطارية
    @State private var isFinished = false

    // MARK: - الألوان (SalisColors فقط)
    private let navy      = SalisColors.navy800      // الخلفية
    private var yellow: Color { colorScheme == .dark ? SalisColors.yellow500 : SalisColors.coral500 }   // خط الشعار (مرجاني في الفاتح مثل التصميم)
    private var indigo: Color { colorScheme == .dark ? SalisColors.indigo400 : Color(red: 166/255, green: 162/255, blue: 236/255) }   // الخط البنفسجي
    private let title     = SalisColors.indigo50     // عنوان «سَلِس» ونص الشرائح
    private let lavender  = SalisColors.indigo100    // جملة الوصف
    private var chipFill: Color { colorScheme == .dark ? SalisColors.navy600 : SalisColors.cardSurface }   // خلفية الشرائح
    private var chipLine: Color { colorScheme == .dark ? SalisColors.indigo500 : SalisColors.glowTop }   // حد الشرائح
    private let coral     = SalisColors.coral500     // نقطة «لعب فردي»
    private let lilac     = Color(red: 166/255, green: 162/255, blue: 236/255)    // نقطة «رحلة تقدّم»

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    /// طول الدورة بالثواني. كل التوقيتات نسبة منه:
    /// الشعار يكتمل عند ٦٠٪ (٣٫٦ ث)، والكلام يخلص تقريباً عند ٤٫٤ ث
    private let duration: Double = 6
    /// كم ننزّل الشعار والكلام تحت (بنقاط التصميم 393×852) — نزّلناها شوي بطلب مها
    private let verticalShift: CGFloat = 50
    /// كم ثانية يبقى الكلام ظاهر قبل ما ننتقل للهوم (عشان يمديه يقراه)
    private let readingTime: Double = 1.5

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / 393          // التصميم مرسوم على عرض 393
            TimelineView(.animation(paused: isFinished || reduceMotion)) { timeline in
                let raw = timeline.date.timeIntervalSince(startDate)
                let t = reduceMotion ? duration * 0.75 : (loops ? raw.truncatingRemainder(dividingBy: duration) : min(raw, duration * 0.9))
                let u = t / duration                // من 0 إلى 1

                ZStack(alignment: .topLeading) {
                    navy.ignoresSafeArea()

                    // الموجات والشعار
                    Canvas { ctx, size in
                        drawWaves(in: &ctx, u: u, s: s)
                    }
                    .environment(\.layoutDirection, .leftToRight)   // الرسم بإحداثيات ثابتة
                    .opacity(reduceMotion ? 1 : globalFade(u))
                    .offset(y: verticalShift * s)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                    // الكلام
                    texts(s: s, t: t)
                        .offset(y: (verticalShift - 60) * s)
                }
            }
        }
        // الإحداثيات مرسومة على كامل الشاشة (393×852)، فلازم نتجاهل الـ Safe Area
        // وإلا ينزل كل شي ٥٩ نقطة
        .ignoresSafeArea()
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { startDate = Date() }
        .task {
            // في التطبيق الحقيقي: نوقف الانميشن بعد ما يثبت على الشعار والكلام، وبعدها ننتقل للهوم
            guard !loops else { return }
            // اهتزاز خفيف وهادي وهو يتحرك، لين يوصل كلمة «سلس» (٦٠٪ من الدورة)
            if !reduceMotion { Task { await movingHaptics() } }
            // مع Reduce Motion كل شي يطلع على طول، فنستنى وقت القراية بس
            let showTime = reduceMotion ? 0 : duration * 0.9 + 0.1
            try? await Task.sleep(for: .seconds(showTime))
            isFinished = true
            try? await Task.sleep(for: .seconds(readingTime + (reduceMotion ? 1.5 : 0)))
            guard !Task.isCancelled else { return }
            onFinish()
        }
    }

    // MARK: - الاهتزاز

    /// نقرات خفيفة جداً كل ربع ثانية، بس وقت ما الخطوط تتموّج:
    /// تبدأ مع أول موجة (١٤٪ من الدورة ≈ ٠٫٩ ث) وتوقف مع آخر موجة (٥١٪ ≈ ٣٫١ ث)
    @MainActor
    private func movingHaptics() async {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.prepare()
        let start = startDate
        try? await Task.sleep(for: .seconds(max(0, duration * 0.144 - Date().timeIntervalSince(start))))
        while Date().timeIntervalSince(start) < duration * 0.511, !Task.isCancelled {
            generator.impactOccurred(intensity: 0.85)
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    // MARK: - الكلام (يطلع واحد ورا الثاني من فوق لتحت)
    @ViewBuilder
    private func texts(s: CGFloat, t: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Text("سَلِس", comment: "اسم التطبيق في شاشة البداية")
                .font(.system(size: 56, weight: .semibold))   // ‏56 غير موجود في SalisFont — مقاس الشعار فقط
                .foregroundStyle(title)
                .fadeDown(textProgress(t, delay: 0), s: s)
                .padding(.top, 504 * s)

            Text("أهلًا بك في سلس، تطبيق مساند لذوي التأتأة\nطُوّر بمساعدة أخصائية تخاطب.", comment: "وصف التطبيق في شاشة البداية")
                .font(SalisFont.body)
                .foregroundStyle(lavender)
                .multilineTextAlignment(.leading)
                .fadeDown(textProgress(t, delay: 0.15), s: s)
                .padding(.top, 584 * s)

            HStack(spacing: 8 * s) {
                chip(LocalizedStringResource("لعب فردي", comment: "شريحة في شاشة البداية"), dot: coral, s: s)
                chip(LocalizedStringResource("لعب جماعي", comment: "شريحة في شاشة البداية"), dot: colorScheme == .dark ? SalisColors.yellow500 : SalisColors.yellow600, s: s)
                chip(LocalizedStringResource("رحلة تقدّم", comment: "شريحة في شاشة البداية"), dot: lilac, s: s)
            }
            .fadeDown(textProgress(t, delay: 0.30), s: s)
            .padding(.top, 664 * s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SalisSpacing.screenMargin)
    }

    private func chip(_ label: LocalizedStringResource, dot: Color, s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Circle().fill(dot).frame(width: 8 * s, height: 8 * s)
            Text(label).font(SalisFont.caption).foregroundStyle(title)
        }
        .padding(.horizontal, SalisSpacing.sm)
        .frame(minHeight: 36)
        .background(chipFill, in: Capsule())
        .overlay(Capsule().stroke(chipLine, lineWidth: SalisBorder.regular))
    }

    /// 0 = مخفي، 1 = ظاهر. يطلع بين 60٪ و 68٪ من الدورة، ويختفي بين 91٪ و 97٪
    private func textProgress(_ t: Double, delay: Double) -> Double {
        var u = (t - delay) / duration
        if loops { u = u - floor(u) } else { u = max(0, min(u, 0.9)) }
        if u < 0.60 { return 0 }
        if u < 0.68 { return ease((u - 0.60) / 0.08) }
        if u < 0.91 { return 1 }
        if u < 0.97 { return 1 - ease((u - 0.91) / 0.06) }
        return 0
    }

    // MARK: - رسم الموجات
    private func drawWaves(in ctx: inout GraphicsContext, u: Double, s: CGFloat) {
        let base = Self.baseY

        // الخط البنفسجي: ينرسم من اليمين (0 → 0.7 ثانية)، يتموج، ويختفي لما يتشكل الشعار
        let purpleDraw = CGFloat(ease(clamp(u / 0.078)))
        let purpleAlpha = 1 - ease(clamp((u - 0.511) / 0.089))
        if purpleDraw > 0, purpleAlpha > 0 {
            let ys = Self.purpleY(at: u)
            let pts = Self.purpleXs.enumerated().map { CGPoint(x: $0.element * s, y: (base + ys[$0.offset]) * s) }
            let path = smoothPath(pts).trimmedPath(from: 1 - purpleDraw, to: 1)
            ctx.stroke(path, with: .color(indigo.opacity(purpleAlpha)),
                       style: StrokeStyle(lineWidth: 2.5 * s, lineCap: .round, lineJoin: .round))
        }

        // الخط الأصفر: ينرسم من اليمين (0.7 → 1.3 ثانية)، يتموج، بعدين يصير «سلس»
        let yellowDraw = CGFloat(ease(clamp((u - 0.078) / 0.066)))
        if yellowDraw > 0 {
            let ys = Self.yellowY(at: u)
            let pts = Self.logo.enumerated().map { CGPoint(x: $0.element.x * s, y: (base + ys[$0.offset]) * s) }
            let width = 3 + 3 * CGFloat(ease(clamp((u - 0.511) / 0.089)))
            let path = smoothPath(pts).trimmedPath(from: 1 - yellowDraw, to: 1)
            ctx.stroke(path, with: .color(yellow),
                       style: StrokeStyle(lineWidth: width * s, lineCap: .round, lineJoin: .round))
        }

        // الحركات: الفتحة والكسرة والسكون
        let h = ease(clamp((u - 0.60) / 0.07))
        if h > 0 {
            let dy = CGFloat(1 - h) * 8
            var c = ctx
            c.opacity = h
            let style = StrokeStyle(lineWidth: 6.6 * s, lineCap: .round)
            // الفتحة (فوق السين الأولى)
            c.stroke(dash(from: CGPoint(x: 285.3, y: 212.1 + dy), mid: CGPoint(x: 303.2, y: 206.0 + dy), to: CGPoint(x: 324.7, y: 198.9 + dy), s: s),
                     with: .color(yellow), style: style)
            // الكسرة (تحت اللام)
            c.stroke(dash(from: CGPoint(x: 219.3, y: 353.1 + dy), mid: CGPoint(x: 237.2, y: 347.0 + dy), to: CGPoint(x: 258.7, y: 339.9 + dy), s: s),
                     with: .color(yellow), style: style)
            // السكون (فوق السين الأخيرة)
            let r: CGFloat = 5.6
            c.stroke(Path(ellipseIn: CGRect(x: (165 - r) * s, y: (206 - r + dy) * s, width: 2 * r * s, height: 2 * r * s)),
                     with: .color(yellow), style: StrokeStyle(lineWidth: 3.9 * s))
        }
    }

    private func dash(from a: CGPoint, mid m: CGPoint, to b: CGPoint, s: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: a.x * s, y: a.y * s))
        p.addQuadCurve(to: CGPoint(x: b.x * s, y: b.y * s),
                       control: CGPoint(x: (2 * m.x - (a.x + b.x) / 2) * s, y: (2 * m.y - (a.y + b.y) / 2) * s))
        return p
    }

    /// يختفي كل شي في آخر الدورة عشان يعيد بنعومة
    private func globalFade(_ u: Double) -> Double {
        guard loops else { return 1 }
        if u < 0.911 { return 1 }
        return 1 - ease(clamp((u - 0.911) / 0.067))
    }

    // MARK: - منحنى ناعم يمر بكل النقاط (Catmull-Rom)
    private func smoothPath(_ p: [CGPoint]) -> Path {
        var path = Path()
        guard p.count > 1 else { return path }
        path.move(to: p[0])
        for i in 0..<(p.count - 1) {
            let p0 = p[max(i - 1, 0)], p1 = p[i], p2 = p[i + 1], p3 = p[min(i + 2, p.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }

    // MARK: - بيانات الموجات
    private struct Frame { var a: Double; var r: Double; var ph: Double }

    // مفاتيح الوقت (نسبة من الدورة) ونفس عددها من الإطارات
    private static let keys: [Double] = [0, 0.144, 0.222, 0.300, 0.378, 0.456, 0.511, 0.600, 1]

    // الأصفر: مسطح ← ٥ موجات بشكل الكلمة ← الشعار (a = 1, r = 0)
    private static let yellowFrames: [Frame] = [
        Frame(a: 0, r: 0, ph: 0), Frame(a: 0, r: 0, ph: 0),
        Frame(a: 2.0, r: 30, ph: 0.0), Frame(a: -1.5, r: 38, ph: 1.6), Frame(a: 2.3, r: 26, ph: 3.1),
        Frame(a: -1.2, r: 32, ph: 4.4), Frame(a: 1.4, r: 12, ph: 5.6),
        Frame(a: 1, r: 0, ph: 0), Frame(a: 1, r: 0, ph: 0)
    ]
    // البنفسجي: نفس الحركة بس أخف، ويرجع مسطح عند الشعار
    private static let purpleFrames: [Frame] = [
        Frame(a: 0, r: 0, ph: 0), Frame(a: 0, r: 0, ph: 0),
        Frame(a: 1.0, r: 20, ph: 0.5), Frame(a: -0.9, r: 24, ph: 2.0), Frame(a: 1.2, r: 18, ph: 3.4),
        Frame(a: -0.7, r: 22, ph: 4.8), Frame(a: 0.6, r: 10, ph: 6.0),
        Frame(a: 0, r: 0, ph: 0), Frame(a: 0, r: 0, ph: 0)
    ]

    private static func yellowY(at u: Double) -> [CGFloat] {
        blend(at: u, frames: yellowFrames) { f in
            logo.map { p in
                CGFloat(f.a) * p.y + CGFloat(f.r * envelope(Double(p.x), 88, 330) * sin(2 * .pi * Double(p.x) / 30 + f.ph))
            }
        }
    }

    private static func purpleY(at u: Double) -> [CGFloat] {
        blend(at: u, frames: purpleFrames) { f in
            purpleXs.map { x in
                CGFloat(f.a) * deviation(at: x - 7) + CGFloat(f.r * envelope(Double(x), 40, 360) * sin(2 * .pi * Double(x) / 22 + f.ph))
            }
        }
    }

    /// يمزج بين إطارين حسب الوقت، بحركة ناعمة
    private static func blend(at u: Double, frames: [Frame], shape: (Frame) -> [CGFloat]) -> [CGFloat] {
        var i = 0
        while i < keys.count - 2 && u > keys[i + 1] { i += 1 }
        let k = ease(clamp((u - keys[i]) / (keys[i + 1] - keys[i])))
        let a = shape(frames[i]), b = shape(frames[i + 1])
        return zip(a, b).map { $0 + ($1 - $0) * CGFloat(k) }
    }

    private static func envelope(_ x: Double, _ from: Double, _ to: Double) -> Double {
        let v = min(max((x - from) / (to - from), 0), 1)
        return pow(sin(.pi * v), 1.4)
    }

    /// ارتفاع شكل الكلمة عند أي x
    private static func deviation(at x: CGFloat) -> CGFloat {
        guard let j = logo.firstIndex(where: { $0.x >= x }) else { return logo.last!.y }
        if j == 0 { return logo[0].y }
        let a = logo[j - 1], b = logo[j]
        let t = b.x == a.x ? 0 : (x - a.x) / (b.x - a.x)
        return a.y + (b.y - a.y) * t
    }

    private static let purpleXs: [CGFloat] = (0..<160).map { CGFloat($0) * 393 / 159 }

    /// خط الأساس على شاشة عرضها 393
    private static let baseY: CGFloat = 290.9

    /// شكل «سلس»: x على الشاشة، y = البعد عن خط الأساس (السالب = فوق)
    private static let logo: [CGPoint] = {
        func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        return [
        P(0.0, 0.0), P(6.5, -0.1), P(9.9, -0.3), P(13.4, -0.3), P(16.9, -0.3), P(20.4, -0.3),
        P(23.9, -0.3), P(27.3, -0.3), P(30.8, -0.3), P(34.3, -0.3), P(37.8, -0.3), P(41.3, -0.3),
        P(44.8, -0.3), P(48.2, -0.3), P(51.7, -0.3), P(55.2, -0.3), P(58.7, -0.3), P(62.2, -0.3),
        P(65.6, -0.3), P(69.1, -0.3), P(72.6, -0.3), P(76.1, -0.3), P(79.6, -0.3), P(83.1, -0.3),
        P(86.5, -0.3), P(90.0, -0.3), P(93.5, -0.3), P(97.0, -0.3), P(100.5, -0.3), P(104.0, -0.3),
        P(107.4, -0.3), P(110.9, -0.3), P(114.4, -0.3), P(117.9, -0.3), P(121.3, 0.0), P(124.5, 1.4),
        P(126.7, 4.0), P(128.1, 7.3), P(129.3, 10.6), P(130.4, 13.9), P(131.6, 17.2), P(133.0, 20.4),
        P(134.3, 23.6), P(135.8, 26.8), P(138.5, 28.9), P(141.8, 28.4), P(143.7, 25.6), P(144.8, 22.3),
        P(145.7, 18.9), P(146.5, 15.5), P(147.2, 12.0), P(147.7, 8.6), P(148.3, 5.1), P(148.9, 1.7),
        P(149.5, -1.8), P(150.0, -5.3), P(150.6, -8.7), P(152.2, -11.8), P(155.2, -12.1), P(157.0, -9.1),
        P(158.5, -6.0), P(160.4, -3.1), P(163.2, -0.9), P(166.3, 0.6), P(169.7, 1.4), P(173.1, 1.0),
        P(176.4, -0.1), P(179.4, -2.0), P(181.8, -4.5), P(183.3, -7.6), P(184.8, -10.8), P(187.5, -12.5),
        P(189.9, -10.3), P(191.1, -7.1), P(192.7, -3.9), P(195.1, -1.4), P(198.1, 0.4), P(201.5, 1.0),
        P(204.7, -0.2), P(207.2, -2.6), P(209.0, -5.6), P(210.2, -8.9), P(211.9, -12.0), P(214.8, -12.5),
        P(216.8, -9.8), P(217.9, -6.4), P(219.6, -3.4), P(222.1, -0.9), P(224.8, 1.2), P(228.0, 2.7),
        P(231.3, 3.7), P(234.8, 4.0), P(238.1, 2.9), P(241.3, 1.5), P(243.9, -0.8), P(245.5, -3.9),
        P(246.6, -7.2), P(247.1, -10.7), P(247.4, -14.2), P(247.7, -17.7), P(247.8, -21.2), P(247.8, -24.7),
        P(248.1, -28.2), P(248.1, -31.7), P(248.3, -35.2), P(248.6, -38.7), P(248.6, -42.2), P(248.7, -45.7),
        P(249.2, -49.1), P(249.5, -52.6), P(249.9, -56.1), P(250.8, -59.5), P(252.4, -62.5), P(255.6, -62.2),
        P(257.1, -59.0), P(257.8, -55.6), P(258.4, -52.2), P(259.0, -48.7), P(259.5, -45.2), P(259.9, -41.7),
        P(260.4, -38.3), P(260.8, -34.8), P(261.2, -31.3), P(261.7, -27.8), P(262.1, -24.3), P(262.4, -20.9),
        P(262.6, -17.4), P(263.1, -13.9), P(263.6, -10.4), P(264.5, -7.0), P(265.8, -3.8), P(268.0, -1.1),
        P(271.0, 0.5), P(274.5, 1.0), P(277.8, 0.0), P(280.7, -1.9), P(282.9, -4.6), P(286.0, -5.7),
        P(288.6, -3.5), P(290.8, -0.8), P(293.7, 1.1), P(297.1, 1.0), P(300.1, -0.8), P(302.5, -3.2),
        P(304.4, -6.2), P(307.5, -6.1), P(309.8, -3.5), P(312.6, -1.4), P(315.9, -0.4), P(319.4, -0.2),
        P(322.9, -0.3), P(326.3, -0.3), P(329.8, -0.3), P(333.3, -0.3), P(336.8, -0.3), P(340.3, -0.3),
        P(343.8, -0.3), P(347.2, -0.3), P(350.7, -0.3), P(354.2, -0.3), P(357.7, -0.3), P(361.2, -0.3),
        P(364.6, -0.3), P(368.1, -0.3), P(371.6, -0.3), P(375.1, -0.3), P(378.6, -0.3), P(382.1, -0.3),
        P(385.5, -0.3), P(393.0, -0.3)
        ]
    }()
}

// MARK: - أدوات صغيرة
private func ease(_ t: Double) -> Double { t * t * (3 - 2 * t) }
private func clamp(_ t: Double) -> Double { min(max(t, 0), 1) }

private extension View {
    /// يظهر وهو نازل شوي من فوق
    func fadeDown(_ p: Double, s: CGFloat) -> some View {
        self.opacity(p).offset(y: CGFloat(1 - p) * -14 * s)
    }
}

#Preview {
    SalisSplashView()
}
