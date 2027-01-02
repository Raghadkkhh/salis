//
//  MountainGameView.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//
import SwiftUI
import AVKit
import Combine

// Reference: supplied 8-A, 8-A2, 8-B, 8-C, 8-D; nominal artboard 393 × 852.
// Apple acoustic gate unchanged. Word bank is presentation content; star flight observes completed only.
private enum Ref {
    static let ridge = Color("PolishRidge")
    static let mountainCrown = Color("PolishMountainCrown")
    static let mountainBase = Color("PolishMountainBase")
    static let mountainShadow = Color("PolishMountainShadow")
    static let glass = Color("PolishGlass")
    static let glassEdge = Color("PolishGlassEdge")
    static let skyDot = Color("PolishSkyDot")
    static let progress = Color("ExactProgress")
    static let bg = Color("ExactGameBackground")
    static let page = Color("ExactResultBackground")
    static let panel = Color("ExactPanel")
    static let card = Color("ExactCard")
    static let inner = Color("ExactInner")
    static let surface = Color("ExactSurface")
    static let border = Color("ExactBorder")
    static let text = Color("ExactText")
    static let secondary = Color("ExactSecondary")
    static let tertiary = Color("ExactTertiary")
    static let control = Color("ExactControl")
    static let indigo = Color("ExactIndigo")
    static let selected = Color("ExactSelected")
    static let yellow = Color("ExactYellow")
    static let orange = Color("ExactOrange")
    static let navy = Color("ExactNavy")
    static let cream = Color("ExactCream")
    static let wave1 = Color("ExactWave1")
    static let wave2 = Color("ExactWave2")
    static let mountain = Color("ExactMountain")
    static let facet = Color("ExactFacet")
}
private extension View {
    func at(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
            alignment: Alignment = .center) -> some View {
        frame(width: w, height: h, alignment: alignment)
            .position(x: x+w/2, y: y+h/2)
    }
    func labelStyle(_ size: CGFloat, _ weight: Font.Weight = .regular,
                    _ color: Color = Ref.text) -> some View {
        font(.system(size: size, weight: weight)).foregroundStyle(color)
    }
}

struct MountainGameView: View {
    @StateObject private var vm = MountainGameViewModel()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shownCount = 0
    @State private var flight: SalisStarFlight?
    @State private var badgePulse = false
    @State private var page: Screen = .intro
    @State private var resultWord = ""
    @State private var tutorialStartsGame = false
    @State private var paused = false
    @State private var confirmExit = false
    @State private var pauseCount = 0
    @State private var pausePosition = 0.0
    @State private var pauseWord = ""
    @State private var resumedAt = -1
    @State private var countdownLeft = 0.0
    @State private var roundID = 0
    @State private var idleWait = 0.0
    @State private var lastNudge = Date.distantPast
    @State private var breathNudge = 0
    @State private var result = 0
    @AppStorage("SalisExactLastStrategy") private var lastStrategy = ""
    @AppStorage("SalisExactLastComfort") private var lastComfort = ""
    private enum Screen: Equatable { case intro, tutorial, game, result, review }
    private var count: Int { min(5, max(0, vm.exercise.completed)) }

    private var currentRepetition: Int {
        if paused { return min(5, pauseCount + 1) }
        if vm.exercise.guidanceAwaitingInhale { return max(1, count) }
        return min(5, count + 1)
    }

    var body: some View {
        ZStack {
            switch page {
            case .intro:
                MountainIntroScreen(
                    landscape: {
                        AnyView(ExactLandscape(position: 0.14, completed: 0,
                                               showHint: false, hint: "", compact: true)
                            .environment(\.layoutDirection, .leftToRight))
                    },
                    onStart: {
                        tutorialStartsGame = true
                        page = .tutorial
                    },
                    onShowTutorial: {
                        tutorialStartsGame = false
                        page = .tutorial
                    },
                    onBack: leave
                )
            case .tutorial:
                MountainTutorialScreen(showsStartButton: tutorialStartsGame,
                                       onStart: start, onClose: { page = .intro })
            case .game:
                GeometryReader { geo in
                    let scale = min(geo.size.width / 393, geo.size.height / 852)
                    ZStack {
                        Ref.bg.ignoresSafeArea()
                        game
                            .frame(width: 393, height: 852)
                            .clipped()
                            .scaleEffect(scale)
                            .frame(width: geo.size.width, height: geo.size.height)
                    }
                }
                .ignoresSafeArea()
                .environment(\.layoutDirection, .leftToRight)
            case .result:
                MountainResultScreen(earned: result, word: resultWord,
                                     onFeedback: { page = .review },
                                     onPlayAgain: start, onClose: leave)
            case .review:
                MountainFeedbackScreen(word: resultWord, userRecording: vm.comparisonRecordingURL,
                                       recordingPending: vm.comparisonRecordingPending) { strategy, comfort in
                    if let strategy { lastStrategy = strategy }
                    if let comfort { lastComfort = comfort }
                    leave()
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .onChange(of: count) { old, new in
            if resumedAt == new { return }
            if page == .game && !paused && new > old {
                collectStar(new)
            } else if page == .game && !paused && new < old {
                resetRewardDisplay()
            }
        }
        .onChange(of: vm.exercise.phase) { _, phase in
            if page == .game && phase == .finished { finishSession() }
            if page == .game && phase == .retry && !paused && countdownLeft <= 0 { nudgeBreath() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background && page == .game && (vm.running || vm.starting) { pause() }
        }
        // Haptics (team rule): a star = success, the result screen = success
        .sensoryFeedback(.success, trigger: count) { old, new in page == .game && new > old && resumedAt != new }
        .sensoryFeedback(.success, trigger: page) { _, new in new == .result }
        .sensoryFeedback(.impact(weight: .medium), trigger: breathNudge)
        .task(id: page == .game ? roundID : -1) {
            guard page == .game else { return }
            await roundTicker()
        }
        .onDisappear { vm.stop(); vm.clearComparisonRecording() }
    }

    private func round(_ symbol: String, label: String, x: CGFloat, y: CGFloat,
                       action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 40, height: 40)
                .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityLabel(label)
        .at(x-2,y-2,44,44)
    }
    private func cta(_ title: String, y: CGFloat, primary: Bool = true,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).labelStyle(17,.semibold,primary ? Ref.navy : Ref.text)
                .frame(width: 353,height: 56)
                .background(primary ? Ref.yellow : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(primary ? Color.clear : Ref.border,lineWidth:1)
                        .allowsHitTesting(false)
                }
                // The transparent secondary button must be tappable edge to edge.
                .contentShape(Rectangle())
        }.buttonStyle(GroupTapStyle()).at(20,y,353,56)
    }
    private func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,
                     _ color:Color,_ radius:CGFloat = 16, border:Bool = false) -> some View {
        RoundedRectangle(cornerRadius: radius).fill(color)
            .overlay(RoundedRectangle(cornerRadius: radius)
                .strokeBorder(border ? Ref.border : .clear,lineWidth:1))
            .at(x,y,w,h)
    }
    private func rightText(_ text:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,
                           size:CGFloat = 17, weight:Font.Weight = .regular,
                           color:Color = Ref.text) -> some View {
        Text(text).labelStyle(size,weight,color)
            .multilineTextAlignment(.trailing)
            .environment(\.layoutDirection,.leftToRight)
            .at(x,y,w,h,alignment:.trailing)
    }

    private var game: some View {
        ZStack {
            Ref.bg
            // Entire game canvas, as in 8-B. No added cards or navigation header.
            ExactLandscape(position:paused ? pausePosition : vm.exercise.position, completed:paused ? pauseCount : count,
                           showHint:!paused && !confirmExit, hint:gameHint, compact:false)
            round("rectangle.portrait.and.arrow.right",label:"إنهاء التمرين",x:333,y:62) {
                confirmExit = true
            }
            round("pause.fill",label:"إيقاف التمرين",x:285,y:62) {
                if !paused { pause() }
            }
            ZStack(alignment:.trailing) {
                Capsule().fill(Ref.progress)
                Capsule().fill(Ref.yellow)
                    .frame(width:160 * CGFloat(Double(paused ? pauseCount : count)/5))
                Circle().fill(Ref.orange).overlay(Circle().strokeBorder(Ref.navy,lineWidth:1.5))
                    .frame(width:16,height:16)
                    .offset(x:-max(0,min(144,CGFloat(Double(paused ? pauseCount : count)/5)*144)))
            }.at(104,78,160,12).accessibilityLabel("تقدم التمرين")
                .accessibilityValue("\(paused ? pauseCount : count) من 5")
            HStack(spacing:8) {
                Text(arabic(paused ? pauseCount : shownCount) + "/٥").labelStyle(15,.bold,Ref.yellow)
                    .contentTransition(.numericText())
                Image(systemName:"star.fill").labelStyle(16,.semibold,Ref.yellow)
            }.scaleEffect(badgePulse ? 1.13 : 1)
                .frame(width:72,height:40)
                .accessibilityLabel("النجوم")
                .accessibilityValue("\(paused ? pauseCount : count) من 5")
                .background(Color("Indigo500").opacity(0.45),in:Capsule())
                .overlay(Capsule().strokeBorder(Color("Indigo500"),lineWidth:1))
                .at(20,62,72,40)
            VStack(spacing:8) {
                HStack(spacing: 5) {
                    Text("التكرار \(arabic(currentRepetition)) من ٥")
                        .labelStyle(13,.semibold,Ref.secondary)
                    if !paused && vm.guidance.showAirMarker {
                        Text("🌬️").font(.system(size: 15))
                            .accessibilityHidden(true)
                    }
                }
                Text(paused ? pauseWord : vm.exercise.word)
                    .underline(!paused && vm.guidance.highlightWord, color: Ref.yellow)
                    .labelStyle(38,.bold,Ref.text)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.horizontal, 6)
                    .accessibilityAddTraits(.isHeader)
            }.frame(width:176,height:112)
                .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(
                    !paused && vm.guidance.highlightWord ? Ref.yellow : Color("Indigo500"),
                    lineWidth: 1))
                .at(112,126,176,112)
            if !paused && !confirmExit {
                guidanceCard
                    .at(20,704,353,112)
                    .allowsHitTesting(false)
            }
            if let flight {
                SalisFlyingStar(flight: flight)
                    .frame(width:393,height:852).allowsHitTesting(false)
            }
            if countdownLeft > 0 && !paused {
                countdownOverlay
            }
            if paused || (!vm.running && !vm.starting && vm.error != nil) {
                stoppedOverlay
            }
            if confirmExit {
                exitOverlay
            }
        }
    }
    // Exit asks first, like the car game. "بطلع" ends the exercise and shows the result.
    private var exitOverlay: some View {
        ZStack {
            Ref.navy.opacity(0.6)
                .onTapGesture { confirmExit = false }
            box(20,250,353,340,Ref.surface,24,border:true)
            Image(systemName: "rectangle.portrait.and.arrow.right")
                .labelStyle(24,.semibold,Color("Indigo200"))
                .frame(width:72,height:72)
                .background(Color("Indigo500").opacity(0.35),in:Circle())
                .accessibilityHidden(true)
                .at(160,282,72,72)
            Text("تبي تطلع؟").labelStyle(22,.bold).at(40,370,313,32)
            Text("بتشوف نتيجتك لين هنا.")
                .labelStyle(15,.regular,Ref.secondary)
                .multilineTextAlignment(.center)
                .at(40,404,313,28)
            Button { confirmExit = false } label: {
                Text("بكمل اللعبة").labelStyle(17,.semibold,Ref.navy)
                    .frame(width:305,height:56).background(Ref.yellow,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(GroupTapStyle()).at(44,452,305,56)
            Button {
                confirmExit = false
                finishSession()
            } label: { Text("بطلع").labelStyle(17,.semibold,Color("Coral400")).frame(width:305,height:44).contentShape(Rectangle()) }
                .buttonStyle(GroupTapStyle()).at(44,518,305,44)
        }
    }
    private var gameHint: String { vm.guidance.shortHint }

    // Mirrors the car game's status card; all values are read-only.
    private var guidanceCard: some View {
        let guide = vm.guidance
        let micActive = vm.running && vm.signal.frameCount > 0 && vm.error == nil
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(guide.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Ref.text)
                Text(guide.detail)
                    .font(.system(size: 13))
                    .foregroundStyle(Ref.secondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.9)
                if micActive {
                    HStack(spacing: 4) {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 9))
                        Text("الميكروفون نشط")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(Ref.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                Circle().stroke(Color("Indigo500"), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: CGFloat(guide.airProgress))
                    .stroke(Ref.yellow, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .linear(duration: 0.12),
                               value: guide.airProgress)
                Image(systemName: guide.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(guide.accent ? Ref.yellow : Ref.secondary)
            }
            .frame(width: 48, height: 48)
            .accessibilityHidden(true)
        }
        .padding(12)
        .frame(width: 353, height: 112)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(Color("Indigo500"), lineWidth: 1))
        .environment(\.layoutDirection, .rightToLeft)
        .accessibilityElement(children: .combine)
        // Do not announce each detector frame or interrupt the speaker.
    }
    // Same look as the car game's pause card and the group games' exit card:
    // an icon in a circle, a title, a yellow button and a text button.
    private var stoppedOverlay: some View {
        ZStack {
            Ref.navy.opacity(0.6)
            box(20,250,353,vm.error == nil ? 306 : 344,Ref.surface,24,border:true)
            Image(systemName: vm.error == nil ? "pause.fill" : "exclamationmark")
                .labelStyle(24,.semibold,Color("Indigo200"))
                .frame(width:72,height:72)
                .background(Color("Indigo500").opacity(0.35),in:Circle())
                .accessibilityHidden(true)
                .at(160,282,72,72)
            Text("اللعبة متوقفة").labelStyle(22,.bold).at(40,370,313,32)
            // Only when the sound fails: say why under the title.
            if let error = vm.error {
                Text(error)
                    .labelStyle(15,.regular,Ref.secondary)
                    .multilineTextAlignment(.center)
                    .at(40,404,313,40)
            }
            Button { resume() } label: {
                Text("بكمل اللعبة").labelStyle(17,.semibold,Ref.navy)
                    .frame(width:305,height:56).background(Ref.yellow,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(GroupTapStyle()).at(44,vm.error == nil ? 422 : 460,305,56)
            Button {
                start()
            } label: { Text("بعيد اللعبة").labelStyle(17,.semibold).frame(width:305,height:44).contentShape(Rectangle()) }
                .buttonStyle(GroupTapStyle()).at(44,vm.error == nil ? 488 : 526,305,44)
        }
    }
    private func resetRewardDisplay() {
        flight = nil
        shownCount = 0
        badgePulse = false
    }

    private func collectStar(_ number: Int) {
        guard (1...5).contains(number) else { return }
        if reduceMotion {
            flight = nil
            shownCount = number
            return
        }
        // The star starts at the same geometry the mountain uses.
        let layout = SalisMountainGeometry(size: CGSize(width: 393, height: 852),
                                          position: vm.exercise.position, compact: false)
        let reward = SalisStarFlight(origin: layout.star(number - 1), began: Date(), number: number)
        flight = reward
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 880_000_000)
            guard flight?.id == reward.id, page == .game, !paused else { return }
            flight = nil
            withAnimation(.easeOut(duration: 0.16)) {
                shownCount = reward.number
                badgePulse = true
            }
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard page == .game, !paused, shownCount == reward.number else { return }
            withAnimation(.easeOut(duration: 0.20)) { badgePulse = false }
        }
    }

    private func finishSession() {
        guard page == .game else { return }
        result = paused ? pauseCount : count
        resultWord = paused ? pauseWord : vm.exercise.word
        // رحلتي: اليوم ينحسب، ونجوم الكلمات تنضاف للشارات
        DailyActivity.recordPractice()
        GameStars.addWords(result)
        page = .result
        paused = false
        resetRewardDisplay()
        if result == 5 { vm.advancePracticeWord() }
        vm.stop()
    }

    private var countdownOverlay: some View {
        VStack(spacing: 12) {
            Text("استعد")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
            Text(arabic(Int(countdownLeft.rounded(.up))))
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white)
                .frame(width: 130, height: 130)
                .background(Circle().fill(Color("Indigo500")))
                .overlay(Circle().stroke(Color("Yellow500"), lineWidth: 4))
        }
        .frame(width: 393, height: 852)
        .allowsHitTesting(false)
    }

    private func roundTicker() async {
        idleWait = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(100))
            guard page == .game, !paused, !confirmExit else { continue }
            if countdownLeft > 0 {
                countdownLeft = max(0, countdownLeft - 0.1)
                idleWait = 0
                if countdownLeft <= 0 { nudgeBreath() }
                continue
            }
            guard vm.ready, vm.running else { continue }
            if vm.exercise.phase == .waiting {
                idleWait += 0.1
                if idleWait >= 6 { nudgeBreath() }
            } else {
                idleWait = 0
            }
        }
    }

    private func nudgeBreath() {
        guard Date.now.timeIntervalSince(lastNudge) > 2 else { return }
        lastNudge = .now
        idleWait = 0
        vm.muteMic(for: 1.0)
        breathNudge += 1
    }

    private func start() {
        paused=false; confirmExit=false; result=0; resultWord=""; resumedAt = -1
        countdownLeft = 3; roundID += 1
        resetRewardDisplay(); vm.stop(); page = .game; vm.start()
    }
    private func resume() {
        let carried = paused ? pauseCount : count
        paused=false; confirmExit=false
        countdownLeft = 3; roundID += 1
        resetRewardDisplay(); shownCount = carried; resumedAt = carried
        vm.stop(); page = .game; vm.start(resumingFrom: carried)
    }
    private func pause() {
        pauseCount=count; pausePosition=vm.exercise.position; pauseWord=vm.exercise.word
        paused=true; flight=nil; shownCount=pauseCount; badgePulse=false; vm.stop()
    }
    private func leave() { resetRewardDisplay(); vm.stop(); vm.clearComparisonRecording(); dismiss() }
    private func arabic(_ n:Int)->String { String(n).map{ ch in ch.wholeNumberValue.map{["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"][$0]} ?? String(ch) }.joined() }
}


// The geometry is a presentation-only projection of the acoustic exercise's
// position. Both the mountain crest and the collected star use this projection.
private struct SalisMountainGeometry {
    let size: CGSize
    let position: Double
    let compact: Bool
    private let span = MountainExercise.span

    var pitch: CGFloat { max(165, size.width * 0.72) / CGFloat(span) }
    var base: CGFloat { size.height * (compact ? 0.87 : 0.79) }
    var rise: CGFloat { size.height * (compact ? 0.39 : 0.33) }
    private var worldWidth: CGFloat { CGFloat(4 + span) * pitch + 116 }
    private var camera: CGFloat {
        let p = min(max(position, 0), 4 + span)
        return min(max(58 + CGFloat(p) * pitch - size.width * 0.36, 0),
                   max(worldWidth - size.width, 0))
    }

    func point(_ value: Double) -> CGPoint {
        let p = min(max(value, 0), 4 + span)
        let fraction = min(max((p - floor(p)) / span, 0), 1)
        // Rounded shoulders, a recognizable mountain silhouette and a
        // precisely continuous baseline through the breathing gaps.
        let triangle = max(0, 1 - abs(2 * fraction - 1))
        let eased = triangle * triangle * (3 - 2 * triangle)
        let elevation = 0.58 * pow(max(0, sin(.pi * fraction)), 1.25) + 0.42 * eased
        return CGPoint(x: size.width - (58 + CGFloat(p) * pitch - camera),
                       y: base - CGFloat(elevation) * rise)
    }

    func star(_ index: Int) -> CGPoint {
        let p = point(Double(index) + span / 2)
        return CGPoint(x: p.x, y: p.y - (compact ? 13 : 23))
    }

    func hill(_ index: Int) -> Path {
        let a = Double(index)
        var path = Path()
        path.move(to: point(a))
        for j in 1...80 { path.addLine(to: point(a + span * Double(j) / 80)) }
        return path
    }
}

private struct SalisStarFlight {
    let origin: CGPoint
    let began: Date
    let number: Int
    let id = UUID()
}

// Decorative only: animation clock never updates the exercise or awards stars.
private struct SalisFlyingStar: View {
    let flight: SalisStarFlight
    var body: some View {
        TimelineView(.animation) { timeline in
            let p = min(1, max(0, timeline.date.timeIntervalSince(flight.began) / 0.88))
            let t = CGFloat(p * p * (3 - 2 * p))
            let a = flight.origin
            let b = CGPoint(x: 70, y: 68)
            let control = CGPoint(x: min(a.x - 54, 120), y: max(104, a.y * 0.32))
            let x = (1-t)*(1-t)*a.x + 2*(1-t)*t*control.x + t*t*b.x
            let y = (1-t)*(1-t)*a.y + 2*(1-t)*t*control.y + t*t*b.y
            ZStack {
                Circle().strokeBorder(Ref.yellow.opacity(p < 0.27 ? 0.55 * (1-p/0.27) : 0), lineWidth: 1.5)
                    .frame(width: 26 + 72 * CGFloat(p), height: 26 + 72 * CGFloat(p))
                    .position(a)
                Image(systemName: "star.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(Ref.yellow)
                    .shadow(color: Ref.yellow.opacity(0.42), radius: 9)
                    .scaleEffect(CGFloat(1 + 0.24 * sin(.pi * p) - 0.35 * p))
                    .rotationEffect(.degrees(115 * p))
                    .position(x: x, y: y)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct ExactLandscape: View {
    let position: Double
    let completed: Int
    let showHint: Bool
    let hint: String
    let compact: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let s = geo.size
            let layout = SalisMountainGeometry(size: s, position: position, compact: compact)
            let bird = layout.point(position)
            ZStack {
                Canvas { ctx, _ in
                    nightSky(ctx, size: s)
                    // A distant, low-contrast horizon kept within Salis' palette.
                    var distant = Path()
                    distant.move(to: CGPoint(x: 0, y: layout.base + 22))
                    distant.addQuadCurve(to: CGPoint(x: s.width * 0.44, y: layout.base + 18),
                                         control: CGPoint(x: s.width * 0.2, y: layout.base - s.height * 0.14))
                    distant.addQuadCurve(to: CGPoint(x: s.width, y: layout.base + 2),
                                         control: CGPoint(x: s.width * 0.74, y: layout.base - s.height * 0.08))
                    distant.addLine(to: CGPoint(x: s.width, y: s.height))
                    distant.addLine(to: CGPoint(x: 0, y: s.height))
                    distant.closeSubpath()
                    ctx.fill(distant, with: .color(Ref.wave1.opacity(scheme == .dark ? 0.43 : 0.45)))

                    for i in 0..<5 {
                        let start = layout.point(Double(i))
                        let end = layout.point(Double(i) + MountainExercise.span)
                        if start.x < -20 || end.x > s.width + 20 { continue }
                        let peak = layout.point(Double(i) + MountainExercise.span / 2)
                        let ridge = layout.hill(i)
                        var silhouette = ridge
                        silhouette.closeSubpath()
                        ctx.fill(silhouette, with: .linearGradient(
                            Gradient(colors: [Ref.mountainCrown, Ref.mountain, Ref.mountainBase]),
                            startPoint: peak, endPoint: CGPoint(x: peak.x, y: layout.base)))

                        // Individual faceted faces follow the exact, curved silhouette.
                        var face = Path()
                        face.move(to: peak)
                        for j in 41...80 {
                            face.addLine(to: layout.point(Double(i) + MountainExercise.span * Double(j) / 80))
                        }
                        face.addLine(to: CGPoint(x: peak.x - layout.pitch * 0.09, y: layout.base))
                        face.addLine(to: CGPoint(x: peak.x - layout.pitch * 0.04, y: peak.y + layout.rise * 0.28))
                        face.closeSubpath()
                        ctx.fill(face, with: .linearGradient(
                            Gradient(colors: [Ref.facet.opacity(0.52), Ref.mountainShadow]),
                            startPoint: peak, endPoint: end))

                        // Fine internal fold, not an obstacle or an extra route.
                        var fold = Path()
                        fold.move(to: peak)
                        fold.addQuadCurve(to: CGPoint(x: peak.x + layout.pitch * 0.13, y: layout.base),
                                          control: CGPoint(x: peak.x + layout.pitch * 0.08, y: peak.y + layout.rise * 0.42))
                        ctx.stroke(fold, with: .color(Ref.ridge.opacity(0.14)),
                                   style: StrokeStyle(lineWidth: 1, lineCap: .round))
                        ctx.stroke(ridge, with: .color(Ref.ridge),
                                   style: StrokeStyle(lineWidth: compact ? 1.5 : 2.2, lineCap: .round, lineJoin: .round))

                        // Only uncollected stars exist on mountains.
                        if i >= completed {
                            let mark = layout.star(i)
                            if scheme == .dark {
                                ctx.fill(Path(ellipseIn: CGRect(x: mark.x - 17, y: mark.y - 17, width: 34, height: 34)),
                                         with: .radialGradient(Gradient(colors: [Ref.yellow.opacity(0.16), .clear]),
                                                               center: mark, startRadius: 1, endRadius: 17))
                            }
                            ctx.draw(Text(Image(systemName: "star.fill"))
                                .font(.system(size: compact ? 16 : 23, weight: .semibold))
                                .foregroundColor(Ref.yellow), at: mark)
                        }
                    }
                    // Ground bed joins every mountain foot to the foreground waves.
                    // It spans the actual gaps, so no bright dotted connectors or seams.
                    ctx.fill(Path(CGRect(x: 0, y: layout.base - 1, width: s.width,
                                         height: s.height - layout.base + 1)), with: .color(Ref.mountainBase))
                    var wave = Path()
                    wave.move(to: CGPoint(x: 0, y: layout.base + 1))
                    wave.addQuadCurve(to: CGPoint(x: s.width * 0.5, y: layout.base + 8),
                                      control: CGPoint(x: s.width * 0.24, y: layout.base - 12))
                    wave.addQuadCurve(to: CGPoint(x: s.width, y: layout.base - 1),
                                      control: CGPoint(x: s.width * 0.76, y: layout.base + 20))
                    wave.addLine(to: CGPoint(x: s.width, y: s.height + 1))
                    wave.addLine(to: CGPoint(x: 0, y: s.height + 1))
                    wave.closeSubpath()
                    ctx.fill(wave, with: .color(Ref.wave1))
                    var front = Path()
                    let y = layout.base + (compact ? 13 : 55)
                    front.move(to: CGPoint(x: 0, y: y + 8))
                    front.addQuadCurve(to: CGPoint(x: s.width * 0.58, y: y + 8),
                                       control: CGPoint(x: s.width * 0.25, y: y - 20))
                    front.addQuadCurve(to: CGPoint(x: s.width, y: y),
                                       control: CGPoint(x: s.width * 0.81, y: y + 26))
                    front.addLine(to: CGPoint(x: s.width, y: s.height + 1))
                    front.addLine(to: CGPoint(x: 0, y: s.height + 1))
                    front.closeSubpath()
                    ctx.fill(front, with: .color(Ref.wave2))
                }
                Image("ExactBird").resizable().scaledToFit()
                    .frame(width: compact ? 96 : 108, height: compact ? 76 : 86)
                    .position(x: bird.x, y: bird.y - (compact ? 26 : 44))
                    .accessibilityHidden(true)
                if showHint {
                    let mountainIndex = min(4, max(0, Int(floor(position))))
                    let starY = layout.star(mountainIndex).y
                    let hintY = max(258, min(bird.y - 107, starY - 48))
                    // The hint follows the bird's side, but always stays inside the screen
                    // (a long hint used to run off the right edge).
                    let side: Alignment = bird.x > s.width * 0.66 ? .trailing
                        : (bird.x < s.width * 0.33 ? .leading : .center)
                    Text(hint).font(.system(size: 15, weight: .bold)).foregroundStyle(Ref.navy)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .padding(.horizontal, 12).frame(minWidth: 136, minHeight: 32)
                        .background(Ref.yellow, in: Capsule())
                        .frame(width: s.width - 40, alignment: side)
                        .position(x: s.width / 2, y: hintY)
                }
            }
        }.accessibilityLabel("مسار العصفور على خمسة جبال")
    }

    private func nightSky(_ ctx: GraphicsContext, size: CGSize) {
        guard scheme == .dark else { return }
        // A fixed, quiet star field, not flashing particles. No stars under the HUD.
        let dots: [(CGFloat, CGFloat, CGFloat, Double)] = [
            (0.09,0.16,1.3,0.48),(0.29,0.09,0.9,0.35),(0.68,0.13,1.0,0.45),
            (0.90,0.20,1.4,0.66),(0.13,0.34,1.5,0.62),(0.24,0.40,0.9,0.31),
            (0.43,0.31,1.2,0.48),(0.69,0.33,1.3,0.55),(0.88,0.37,1.1,0.49),
            (0.05,0.48,0.8,0.36),(0.33,0.53,1.2,0.46),(0.79,0.48,1.0,0.42),
            (0.96,0.60,1.4,0.57),(0.54,0.39,0.8,0.30),(0.63,0.23,0.8,0.28)
        ]
        for (i, dot) in dots.enumerated() {
            let (x, y, radius, opacity) = dot
            let pt = CGPoint(x: x * size.width, y: y * size.height)
            let r = compact ? radius * 0.8 : radius
            let base: Color = i % 5 == 0 ? Ref.yellow : Ref.skyDot
            let color: Color = base.opacity(opacity)
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            ctx.fill(Path(ellipseIn: rect), with: .color(color))
        }
    }
}
#Preview { MountainGameView() }



private struct MountainStrategyInfo: Identifiable {
    var id: String { assetName }
    let assetName: String
    let icon: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
}
private struct MountainHowToStep: Identifiable {
    var id: Int { number }
    let number: Int
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
}

// Same design tokens and screen structure as CarGameScreens, adapted for words.
private enum MountainIntroContent {
    static let strategies: [MountainStrategyInfo] = [
        MountainStrategyInfo(assetName: "ExactEasyIcon", icon: "wind", title: "البدء السهل", detail: "ابدأ الصوت تدريجيًا وبلطف."),
        MountainStrategyInfo(assetName: "ExactLightIcon", icon: "waveform.path", title: "التلامس الخفيف", detail: "انطق الحروف بلمسة خفيفة دون ضغط.")
    ]
    static let steps: [MountainHowToStep] = [
        MountainHowToStep(number: 1, title: "شاهد", detail: "شرح اللعبة"),
        MountainHowToStep(number: 2, title: "انطق الكلمة", detail: "بالاستراتيجية"),
        MountainHowToStep(number: 3, title: "وجّه العصفور", detail: "بصوتك")
    ]
}

struct MountainIntroScreen: View {

    let landscape: () -> AnyView
    var onStart: () -> Void = {}
    var onShowTutorial: () -> Void = {}
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack(alignment: .bottom) {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: 0) {
                landscape()
                    .frame(height: 300)
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            ViewThatFits(in: .vertical) {
                sheet
                ScrollView { sheet }
                    .scrollIndicators(.hidden)
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .topLeading) { backButton }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var backButton: some View {

        Button { onBack?() } label: {
            Image(systemName: "chevron.right")
                .font(.system(size: SalisIcon.regular, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                .background(Color.white.opacity(0.15), in: Circle())
        }
        .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
        .padding(.top, SalisSpacing.xs)
        .padding(.horizontal, SalisSpacing.screenMargin)
        .accessibilityLabel("رجوع")
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                    Text("هضبة الكلمات")
                        .font(.system(.title, weight: .bold))
                        .foregroundStyle(Color("Indigo50"))
                    Text("٥ تكرارات")
                        .font(.system(.footnote))
                        .foregroundStyle(Color("Indigo200"))
                }
                Spacer()
            }

            HStack(spacing: SalisSpacing.gutter) {
                ForEach(MountainIntroContent.strategies) { MountainStrategyCard(info: $0) }
            }
            .padding(.top, SalisSpacing.lg)

            VStack(alignment: .leading, spacing: SalisSpacing.md) {
                Text("كيف تلعب؟")
                    .font(.system(.callout, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                HStack(alignment: .top, spacing: SalisSpacing.gutter) {
                    ForEach(MountainIntroContent.steps) { MountainStepView(step: $0) }
                }
            }
            .padding(.top, SalisSpacing.xl)

            Spacer(minLength: SalisSpacing.md)

            Button(action: onStart) {
                Text(SalisButtonLabel.start)
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"),
                                in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .padding(.top, SalisSpacing.xl)
        .padding(.bottom, SalisSpacing.xxl)
        .frame(maxWidth: .infinity)
        .frame(maxHeight: 590)
        .background(
            Color("Navy800")
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet,
                                                  topTrailingRadius: SalisRadius.sheet))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var tutorialButton: some View {
        Button(action: onShowTutorial) {
            Text("شرح اللعبة")
                .font(SalisFont.secondary)
                .foregroundStyle(Color("Indigo50"))
                .padding(.horizontal, SalisSpacing.md)
                .frame(minHeight: SalisSize.secondaryButtonHeight)
                .mountainGlassCapsule()
        }
    }
}

private extension View {
    @ViewBuilder
    func mountainGlassCapsule() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(Color("Indigo500").opacity(0.35)).interactive(), in: Capsule())
        } else {
            self
                .background(Color("Indigo500").opacity(0.5), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
    }
}

private enum MountainStrategyCardSpacing {
    static let height: CGFloat = 154
    static let iconToTitle: CGFloat = 18.6
    static let titleToDetail: CGFloat = 8
}

private struct MountainStrategyCard: View {
    let info: MountainStrategyInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MountainStrategyIcon(info: info)
                .frame(maxWidth: .infinity)
            Text(info.title)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .lineLimit(2, reservesSpace: true)
                .padding(.top, MountainStrategyCardSpacing.iconToTitle)
            Text(info.detail)
                .font(.system(.caption))
                .lineSpacing(2)
                .foregroundStyle(Color("Indigo200"))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, MountainStrategyCardSpacing.titleToDetail)
        }
        .padding(SalisSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(minHeight: MountainStrategyCardSpacing.height, alignment: .top)
        .background(Color("CardSurface"),
                    in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
        .accessibilityElement(children: .combine)
    }
}

private struct MountainStrategyIcon: View {
    let info: MountainStrategyInfo

    var body: some View {
        Group {
            if UIImage(named: info.assetName) != nil {
                Image(info.assetName)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: info.icon)
                    .font(.system(size: 24, weight: .regular))
            }
        }
        .foregroundStyle(Color("Yellow500"))
        .frame(width: 52, height: 19)
    }
}

private struct MountainStepView: View {
    let step: MountainHowToStep

    var body: some View {
        VStack(spacing: 0) {
            Text("\(step.number)")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 32, height: 32)
                .background(Color("Indigo400"), in: Circle())
            Text(step.title)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Color("Indigo50"))
                .multilineTextAlignment(.center)
                .padding(.top, SalisSpacing.sm)
            Text(step.detail)
                .font(.system(.caption))
                .foregroundStyle(Color("Indigo200"))
                .multilineTextAlignment(.center)
                .padding(.top, SalisSpacing.xxs)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("الخطوة \(step.number): \(String(localized: step.title)) \(String(localized: step.detail))"))
    }
}

struct MountainTutorialScreen: View {
    var showsStartButton = false
    var onStart: () -> Void = {}
    var onClose: () -> Void = {}

    @State private var player: AVPlayer? = {
        guard let url = Bundle.main.url(forResource: "SalisEasyOnsetTutorial", withExtension: "mp4") else { return nil }
        return AVPlayer(url: url)
    }()

    @State private var isPlaying = false
    @State private var playbackError: String?
    @State private var hintShake = 0
    @State private var hintBuzz = 0
    @State private var watchedSeconds = 0
    @AppStorage("salisMountainTutorialWatchedDayOnce") private var watchedOnce = false
    private var canStart: Bool { watchedOnce || player == nil }

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: SalisSpacing.md) {
                VStack(spacing: SalisSpacing.md) {
                    header
                    ScrollView {
                        VStack(spacing: SalisSpacing.md) {
                            video
                            if let playbackError { Text(playbackError).foregroundStyle(Color("Coral500")) }
                            instructions
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                .padding(SalisSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color("Navy800"), in: RoundedRectangle(cornerRadius: SalisRadius.sheet))
                .overlay(
                    RoundedRectangle(cornerRadius: SalisRadius.sheet)
                        .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                )

                if showsStartButton {
                    Button { player?.pause(); onStart() } label: {
                        Text(SalisButtonLabel.start)
                            .font(SalisFont.button)
                            .foregroundStyle(Color("Navy800"))
                            .frame(maxWidth: .infinity)
                            .frame(height: SalisSize.primaryButtonHeight)
                            .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    }
                    .disabled(!canStart)
                    .opacity(canStart ? 1 : 0.4)
                }
            }
            .padding(.horizontal, SalisSpacing.screenMargin)
            .padding(.vertical, SalisSpacing.md)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: hintBuzz)
        .task {
            guard showsStartButton else { return }
            try? await Task.sleep(for: .seconds(2))
            // أول استخدام فقط: يكرر التنبيه لين يشغّل المقطع
            // بعدها: اهتزاز واحد بس
            repeat {
                guard !Task.isCancelled, !isPlaying else { return }
                hintBuzz += 1
                hintShake += 1
                if canStart { return }
                try? await Task.sleep(for: .seconds(3))
            } while !Task.isCancelled && !canStart
        }
        .onDisappear { player?.pause() }
    }

    private func playVideo() {
        guard let player else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
            player.play()
        } catch { playbackError = "تعذّر تشغيل الفيديو." }
    }

    private var header: some View {
        HStack {
            Button { player?.pause(); onClose() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
            Spacer()
            Text("شرح اللعبة")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .padding(.horizontal, SalisSpacing.md)
                .frame(minHeight: SalisSize.secondaryButtonHeight)
                .background(Color("Indigo500").opacity(0.5), in: Capsule())
        }
    }

    private var video: some View {
        Group {
            if let player {
                ZStack {
                    VideoPlayer(player: player)
                    if !isPlaying {
                        Button { playVideo() } label: {
                            ZStack {
                                Circle().fill(Color.black.opacity(0.35)).frame(width: 84, height: 84)
                                Circle().fill(Color("Yellow500")).frame(width: 58, height: 58)
                                Image(systemName: "play.fill").foregroundStyle(Color("Navy800"))
                            }
                        }
                        .accessibilityLabel("تشغيل الفيديو")
                    }
                    if showsStartButton && !isPlaying {
                        TutorialHintPill(shake: hintShake)
                            .offset(y: -70)
                    }
                }
                .onReceive(player.publisher(for: \.timeControlStatus)) { status in
                    isPlaying = status != .paused
                }
                .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                    // يفتح الزر بعد ٢٠ ثانية مشاهدة فعلية
                    if player.timeControlStatus == .playing {
                        watchedSeconds += 1
                        if watchedSeconds >= 20 { watchedOnce = true }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { _ in
                    player.seek(to: .zero)
                    isPlaying = false
                    watchedOnce = true
                }
            } else {
                placeholder
            }
        }
        .aspectRatio(0.94, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: SalisRadius.button))
    }

    private var placeholder: some View {
        VStack(spacing: SalisSpacing.sm) {
            Image(systemName: "video.slash").font(.largeTitle)
            Text("الفيديو غير متاح")
                .font(SalisFont.secondary)
        }
        .foregroundStyle(Color("Indigo200"))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("GameBlack"))
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text("التعليمات:")
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Yellow300"))
            Text("هضبة الكلمات · البدء السهل والتلامس الخفيف")
                .font(SalisFont.secondary)
                .foregroundStyle(Color("Indigo50"))
            Text("يرجى اللعب في غرفة هادئة بعيدة عن الازعاج لضمان دقة التقاط الصوت، ويفضل ارتداء سماعات الرأس للحصول على أفضل تجربة لعب.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo100"))
            Text("طريقة اللعب:\n\nالصعود: خذ نفسًا، ثم ابدأ بإخراج الهواء برفق وانطق الكلمة تدريجيًا ليصعد العصفور إلى قمة الجبل.\n\nالنزول: بعد انتهاء الكلمة، خذ شهيقًا مريحًا عندما يظهر التنبيه ليبدأ العصفور بالنزول.\n\nالتكرار: انطق الكلمة مجددًا مع الزفير ليصعد العصفور إلى الجبل التالي، وكرّر ذلك خمس مرات.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface").opacity(0.6), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }
}

struct MountainResultScreen: View {
    let earned: Int
    let word: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var onFeedback: () -> Void = {}
    var onPlayAgain: () -> Void = {}
    var onClose: () -> Void = {}

    @State private var filledStars = 0
    @State private var shownCount = 0

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(spacing: SalisSpacing.xl) {
                header
                Spacer(minLength: 0)
                starBadge
                VStack(spacing: SalisSpacing.xs) {
                    Text("أحسنت")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color("Indigo50"))
                    Text("واصل التدريب على الاستراتيجية.")
                        .font(SalisFont.secondary)
                        .foregroundStyle(Color("Indigo100"))
                }
                statsCard
                Spacer(minLength: 0)
                buttons
            }
            .padding(SalisSpacing.screenMargin)
        }
        .sensoryFeedback(.success, trigger: shownCount) { old, new in
            new > old
        }
        .task { await revealStars() }
    }

    private func revealStars() async {
        do { try await Task.sleep(for: .milliseconds(150)) } catch { return }
        let total = min(5, max(0, earned))
        if reduceMotion { filledStars = total; shownCount = total; return }
        guard total > 0 else { return }
        for index in 1...total {
            guard !Task.isCancelled else { return }
            filledStars = index
            withAnimation(.easeOut(duration: 0.2)) { shownCount = index }
            do { try await Task.sleep(for: .milliseconds(650)) } catch { return }
        }
    }

    private func starSlot(_ index: Int, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        ZStack {
            Image(systemName: "star")
                .font(.system(size: size))
                .foregroundStyle(Color("Indigo300"))
            Image(systemName: "star.fill")
                .font(.system(size: size))
                .foregroundStyle(Color("Yellow500"))
                .scaleEffect(filledStars > index ? 1 : 0.2)
                .opacity(filledStars > index ? 1 : 0)
                .animation(.spring(duration: 0.5, bounce: 0.5), value: filledStars)
        }
        .offset(x: x, y: y)
    }

    private var header: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: SalisIcon.close, weight: .semibold))
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                    .background(Color.white.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
            }
            .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.minTouchTarget)
            .accessibilityLabel("إغلاق")
            Spacer()
            Text("نتيجة التمرين")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
        }
    }

    private var starBadge: some View {
        ZStack {
            Circle().fill(Color("GlowBottom")).frame(width: 172, height: 172)
            Circle().stroke(Color("Indigo500"), lineWidth: SalisBorder.regular).frame(width: 148, height: 148)
            starSlot(0, size: 34, x: 96, y: -36)
            starSlot(1, size: 80, x: 0, y: 0)
            starSlot(2, size: 34, x: -96, y: -36)
            starSlot(3, size: 29, x: 91, y: 66)
            starSlot(4, size: 29, x: -91, y: 66)
            Circle().fill(Color("Indigo200")).frame(width: 6, height: 6).offset(x: -104, y: -78)
            Circle().fill(Color("Indigo50")).frame(width: 5, height: 5).offset(x: 104, y: -80)
            Circle().fill(Color("Coral500")).frame(width: 6, height: 6).offset(x: -112, y: 6)
            Circle().fill(Color("Indigo200")).frame(width: 6, height: 6).offset(x: 108, y: 20)
        }
        .frame(height: 190)
        .accessibilityHidden(true)
    }

    private var statsCard: some View {
        HStack {
            stat(value: "\(shownCount)/5", label: "نجوم",
                 icon: "star.fill", tint: Color("Indigo50"), iconColor: Color("Yellow500"))
            Divider().overlay(Color("Indigo500"))
            stat(value: "\(earned)/5", label: "تكرارات مكتملة",
                 icon: "checkmark", tint: Color("Coral500"), iconColor: Color("Coral500"))
        }
        .padding(SalisSpacing.cardPadding)
        .frame(height: 124)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card)
                .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
        )
    }

    private func stat(value: String, label: LocalizedStringKey, icon: String,
                      tint: Color, iconColor: Color) -> some View {
        VStack(spacing: SalisSpacing.xxs) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(iconColor)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.16), in: Circle())
            Text(value)
                .font(SalisFont.title)
                .monospacedDigit()
                .foregroundStyle(Color("Indigo50"))
            Text(label)
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: SalisSpacing.sm) {
            Button(action: onFeedback) {
                Text("كيف كانت تجربتك؟")
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
            Button(action: onPlayAgain) {
                Text(earned == 5 ? "الكلمة التالية" : "العب مرة ثانية")
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Indigo50"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: SalisRadius.button)
                            .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                    )
            }
        }
    }
}

struct MountainFeedbackScreen: View {
    let word: String
    let userRecording: URL?
    let recordingPending: Bool
    var onDone: (String?, String?) -> Void

    @State private var player = ModelAudioPlayer()

    @State private var applied: Bool? = nil
    @State private var feeling: Feeling? = nil

    enum Feeling: CaseIterable {
        case easy, fine, hard

        var value: String {
            switch self {
            case .easy: return "مريح"
            case .fine: return "مناسب"
            case .hard: return "احتجت جهدًا"
            }
        }

        var title: LocalizedStringKey {
            switch self {
            case .easy: return "مريح"
            case .fine: return "مناسب"
            case .hard: return "احتجت جهدًا"
            }
        }
    }

    var body: some View {
        ZStack {
            Color("GameBlack").ignoresSafeArea()

            VStack(alignment: .leading, spacing: SalisSpacing.lg) {
                topArea
                    .padding(.horizontal, SalisSpacing.screenMargin)
                sheet
            }
        }
        .onDisappear { player.stop() }
    }

    private var topArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button("تخطّى") { player.stop(); onDone(nil, nil) }
                    .font(SalisFont.secondary)
                    .foregroundStyle(Color("Indigo50"))
                    .frame(minHeight: SalisSize.minTouchTarget)
                Spacer()
                Text("هضبة الكلمات")
                    .font(SalisFont.secondary)
                    .foregroundStyle(Color("Indigo50"))
                    .padding(.horizontal, SalisSpacing.md)
                    .frame(minHeight: SalisSize.secondaryButtonHeight)
                    .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
                    .overlay(
                        RoundedRectangle(cornerRadius: SalisRadius.button)
                            .stroke(Color("Indigo500"), lineWidth: SalisBorder.regular)
                    )
            }
            Text("كيف كانت التجربة؟")
                .font(SalisFont.title)
                .foregroundStyle(Color("Indigo50"))
                .padding(.top, SalisSpacing.md)
            Text("ركّز على تطبيق الاستراتيجية، لا طلاقة الكلام.")
                .font(SalisFont.caption)
                .foregroundStyle(Color("Indigo200"))
                .padding(.top, SalisSpacing.xs)
        }
    }

    private var sheet: some View {
        VStack(spacing: SalisSpacing.md) {
            ScrollView {
                VStack(spacing: SalisSpacing.md) {
                    // Only when the player reached the word and recorded it (or it's still being saved)
                    if hasRecording || recordingPending { compareCard }
                    feelingCard
                }
            }
            .scrollIndicators(.hidden)

            Button { player.stop(); onDone(applied.map { $0 ? "نعم" : "ليس بعد" }, feeling?.value) } label: {
                Text(SalisButtonLabel.saveAndContinue)
                    .font(SalisFont.button)
                    .foregroundStyle(Color("Navy800"))
                    .frame(maxWidth: .infinity)
                    .frame(height: SalisSize.primaryButtonHeight)
                    .background(Color("Yellow500"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
        }
        .padding(SalisSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Color("Navy800")
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: SalisRadius.sheet,
                                                  topTrailingRadius: SalisRadius.sheet))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var hasRecording: Bool {
        userRecording.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }

    private var compareCard: some View {
        card(title: "قارن تسجيلك بالنموذج", subtitle: "استمع للنموذج ثم لصوتك") {
            wordBlock
        }
    }

    private var wordBlock: some View {
        let modelKey = MountainComparisonCatalog.resource(for: word) ?? ""
        let modelURL = MountainComparisonCatalog.url(for: word)
        let userKey = "bird_user"
        let userURL = userRecording.flatMap {
            FileManager.default.fileExists(atPath: $0.path) ? $0 : nil
        }

        return VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            Text(word)
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))

            audioRow(title: "النموذج الصوتي", buttonColor: Color("Coral500"),
                     playedColor: Color("Coral500"), restColor: Color("Indigo300"),
                     played: Int(player.progress(for: modelKey) * 20),
                     isEnabled: modelURL != nil,
                     isPlaying: player.isPlaying(modelKey)) {
                if let modelURL { player.toggle(key: modelKey, url: modelURL) }
            }

            audioRow(title: "تسجيلك", buttonColor: Color("Indigo400"),
                     playedColor: Color("Indigo50"), restColor: Color("Indigo50"),
                     played: Int(player.progress(for: userKey) * 20),
                     isEnabled: userURL != nil,
                     isPlaying: player.isPlaying(userKey)) {
                if let userURL { player.toggle(key: userKey, url: userURL) }
            }

            if userURL == nil {
                Text(recordingPending ? "جاري تجهيز تسجيلك…" : "لم يتوفر تسجيل لهذا التمرين.")
                    .font(SalisFont.caption)
                    .foregroundStyle(Color("Indigo200"))
            }
            if modelURL == nil {
                Text("النموذج الصوتي غير متاح.")
                    .font(SalisFont.caption)
                    .foregroundStyle(Color("Indigo200"))
            }

            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text("هل طبّقت الاستراتيجية؟")
                    .font(SalisFont.caption.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                Text("البدء السهل والتلامس الخفيف")
                    .font(SalisFont.caption)
                    .foregroundStyle(Color("Indigo200"))
            }
            .padding(.top, SalisSpacing.xs)

            HStack(spacing: SalisSpacing.sm) {
                choice("نعم", selected: applied == true, showsCheck: true,
                       minHeight: SalisSize.secondaryButtonHeight) { applied = true }
                choice("ليس بعد", selected: applied == false, showsCheck: false,
                       minHeight: SalisSize.secondaryButtonHeight) { applied = false }
            }
        }
    }

    private var feelingCard: some View {
        card(title: "كيف شعرت أثناء التمرين؟", subtitle: nil) {
            HStack(spacing: SalisSpacing.sm) {
                ForEach(Feeling.allCases, id: \.self) { f in
                    choice(f.title, selected: feeling == f, showsCheck: false) { feeling = f }
                }
            }
        }
    }

    private func card<Content: View>(title: LocalizedStringKey, subtitle: LocalizedStringKey?,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
                Text(title)
                    .font(SalisFont.secondary.weight(.semibold))
                    .foregroundStyle(Color("Indigo50"))
                if let subtitle {
                    Text(subtitle)
                        .font(SalisFont.caption)
                        .foregroundStyle(Color("Indigo200"))
                }
            }
            content()
        }
        .padding(SalisSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("CardSurface"), in: RoundedRectangle(cornerRadius: SalisRadius.card))
    }

    private func audioRow(title: LocalizedStringKey, buttonColor: Color,
                          playedColor: Color, restColor: Color, played: Int,
                          isEnabled: Bool, isPlaying: Bool,
                          action: @escaping () -> Void) -> some View {
        HStack(spacing: SalisSpacing.sm) {
            Text(title)
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(Color("Indigo50"))
                .frame(width: 84, alignment: .leading)
            MountainWaveformView(playedCount: played, playedColor: playedColor, restColor: restColor)
            Spacer(minLength: 0)
            Button(action: action) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .foregroundStyle(Color("Indigo50"))
                    .frame(width: 48, height: 48)
                    .background(buttonColor, in: RoundedRectangle(cornerRadius: SalisRadius.button))
            }
            .disabled(!isEnabled)
            .accessibilityLabel(title)
            .accessibilityValue(isPlaying ? "قيد التشغيل" : "متوقف")
        }
        .padding(SalisSpacing.xs)
        .background(Color("GlowBottom"), in: RoundedRectangle(cornerRadius: SalisRadius.button))
        .opacity(isEnabled ? 1 : 0.5)
    }

    private func choice(_ title: LocalizedStringKey, selected: Bool, showsCheck: Bool,
                        minHeight: CGFloat = SalisSize.primaryButtonHeight,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: SalisSpacing.xs) {
                if selected && showsCheck { Image(systemName: "checkmark") }
                Text(title)
            }
            .font(SalisFont.secondary.weight(selected ? .semibold : .regular))
            .foregroundStyle(Color("Indigo50"))
            .frame(maxWidth: .infinity)
            .frame(minHeight: minHeight)
            .background(selected ? Color("Indigo500") : Color("Navy800"),
                        in: RoundedRectangle(cornerRadius: SalisRadius.button))
            .overlay(
                RoundedRectangle(cornerRadius: SalisRadius.button)
                    .stroke(selected ? Color("Indigo300") : Color("Navy800"),
                            lineWidth: SalisBorder.selected)
            )
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct MountainWaveformView: View {
    let playedCount: Int
    let playedColor: Color
    let restColor: Color

    private let heights: [CGFloat] = [0.3, 0.5, 0.4, 0.7, 0.9, 0.6, 1, 0.8, 0.5, 0.65,
                                      0.45, 0.3, 0.55, 0.75, 0.6, 0.4, 0.5, 0.35, 0.6, 0.45]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(heights.enumerated()), id: \.offset) { i, v in
                Capsule()
                    .fill(i < playedCount ? playedColor : restColor.opacity(0.7))
                    .frame(width: 3, height: max(4, 34 * v))
            }
        }
        .frame(height: 36)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

