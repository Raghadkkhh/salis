//
//  MountainGameView.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//
import SwiftUI
import AVKit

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
    @State private var tutorial = false
    @State private var paused = false
    @State private var confirmExit = false
    @State private var pauseCount = 0
    @State private var pausePosition = 0.0
    @State private var pauseWord = ""
    @State private var result = 0
    @State private var strategy: String? = nil
    @State private var comfort: String? = nil
    @State private var player: AVPlayer? = nil
    @AppStorage("SalisExactLastStrategy") private var lastStrategy = ""
    @AppStorage("SalisExactLastComfort") private var lastComfort = ""
    private enum Screen: Equatable { case intro, game, result, review }
    private var count: Int { min(5, max(0, vm.exercise.completed)) }

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / 393, geo.size.height / 852)
            ZStack {
                (page == .result || page == .review ? Ref.page : Ref.bg).ignoresSafeArea()
                ZStack {
                    switch page {
                    case .intro: intro
                    case .game: game
                    case .result: resultPage
                    case .review: review
                    }
                    if tutorial { tutorialPage }
                }
                .frame(width: 393, height: 852)
                .clipped()
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.layoutDirection, .leftToRight)
        .environment(\.locale, Locale(identifier: "ar"))
        .onChange(of: count) { old, new in
            if page == .game && !paused && new > old {
                collectStar(new)
            } else if page == .game && !paused && new < old {
                resetRewardDisplay()
            }
        }
        .onChange(of: vm.exercise.phase) { _, phase in
            if page == .game && phase == .finished { finishSession() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background && page == .game && (vm.running || vm.starting) { pause() }
        }
        .onDisappear { player?.pause(); vm.stop() }
    }

    private func round(_ symbol: String, label: String, x: CGFloat, y: CGFloat,
                       action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Ref.text)
                .frame(width: 40, height: 40)
                .background(Ref.control, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
        }.buttonStyle(.plain).at(20,y,353,56)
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

    private var intro: some View {
        ZStack {
            Ref.bg
            ExactLandscape(position:0.14, completed:0, showHint:false, hint:"", compact:true)
                .at(0,0,393,264)
            round("chevron.right",label:"رجوع",x:333,y:48) { dismiss() }
            box(0,264,393,588,Ref.panel,24)
            rightText("هضبة الكلمات",140,280,233,36,size:28,weight:.bold)
            rightText("٥ تكرارات",180,320,193,20,size:15,color:Ref.secondary)
            Button { openTutorial() } label: {
                Text("شرح اللعبة").labelStyle(15,.semibold)
                    .frame(width:96,height:36)
                    .background(Ref.card,in:Capsule())
                    .overlay(Capsule().strokeBorder(Ref.border,lineWidth:1))
            }.buttonStyle(.plain).at(20,288,96,36)
            strategyCard(x:201, title:"البدء السهل", detail:"ابدأ الصوت تدريجيًا\nوبلطف.", asset:"ExactEasyIcon")
            strategyCard(x:20, title:"التلامس الخفيف",detail:"انطق الحروف بلمسة\nخفيفة دون ضغط.",asset:"ExactLightIcon")
            rightText("كيف تلعب؟",20,524,353,28,weight:.semibold)
            // Physical RTL order; each column occupies exactly one third of
            // the same inset width as the cards and the play button.
            HStack(spacing: 0) {
                step("٣","وجّه العصفور","بصوتك").accessibilitySortPriority(1)
                step("٢","انطق الكلمة","بالاستراتيجية").accessibilitySortPriority(2)
                step("١","شاهد","شرح اللعبة").accessibilitySortPriority(3)
            }.at(20,568,353,84)
            cta("انطلق",y:768) { start() }
        }
    }
    private func strategyCard(x:CGFloat,title:String,detail:String,asset:String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius:16).fill(Ref.card)
                .overlay(RoundedRectangle(cornerRadius:16).strokeBorder(Ref.border,lineWidth:1))
            Image(asset).resizable().scaledToFit().at(104,16,56,28)
                .accessibilityHidden(true)
            rightText(title,12,60,144,28,weight:.semibold)
            rightText(detail,12,92,144,44,size:13,color:Ref.secondary)
        }.at(x,356,172,152)
    }
    private func step(_ digit:String,_ title:String,_ detail:String) -> some View {
        VStack(spacing:8) {
            Text(digit).labelStyle(15,.semibold,.white).frame(width:32,height:32)
                .background(Ref.selected,in:Circle())
            Text(title).labelStyle(15,.semibold)
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(height:18)
            Text(detail).labelStyle(13,.regular,Ref.tertiary)
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(height:18)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal,2)
        .frame(width:353.0 / 3.0,height:84)
        .accessibilityElement(children:.combine)
    }

    private var game: some View {
        ZStack {
            Ref.bg
            // Entire game canvas, as in 8-B. No added cards or navigation header.
            ExactLandscape(position:paused ? pausePosition : vm.exercise.position, completed:paused ? pauseCount : count,
                           showHint:true, hint:gameHint, compact:false)
            round("rectangle.portrait.and.arrow.right",label:"إنهاء التمرين",x:333,y:48) {
                confirmExit = true
            }
            round("pause.fill",label:"إيقاف التمرين",x:285,y:48) {
                if !paused { pause() }
            }
            ZStack(alignment:.trailing) {
                Capsule().fill(Ref.progress)
                Capsule().fill(Ref.yellow)
                    .frame(width:160 * CGFloat(Double(paused ? pauseCount : count)/5))
                Circle().fill(Ref.orange).overlay(Circle().strokeBorder(Ref.navy,lineWidth:1.5))
                    .frame(width:16,height:16)
                    .offset(x:-max(0,min(144,CGFloat(Double(paused ? pauseCount : count)/5)*144)))
            }.at(104,64,160,12).accessibilityLabel("تقدم التمرين")
                .accessibilityValue("\(paused ? pauseCount : count) من 5")
            HStack(spacing:8) {
                Text(arabic(paused ? pauseCount : shownCount) + "/٥").labelStyle(15,.bold)
                    .contentTransition(.numericText())
                Image(systemName:"star.fill").labelStyle(16,.semibold,Ref.yellow)
            }.scaleEffect(badgePulse ? 1.13 : 1)
                .frame(width:72,height:40)
                .accessibilityLabel("النجوم")
                .accessibilityValue("\(paused ? pauseCount : count) من 5")
                .background(Ref.inner,in:Capsule()).overlay(Capsule().strokeBorder(Ref.border,lineWidth:1))
                .at(20,48,72,40)
            VStack(spacing:8) {
                Text("التكرار \(arabic(min(5,(paused ? pauseCount : count)+1))) من ٥")
                    .labelStyle(13,.semibold,Ref.secondary)
                Text(paused ? pauseWord : vm.exercise.word).labelStyle(38,.bold,Ref.text)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
            }.frame(width:176,height:112)
                .background {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(LinearGradient(colors: [Ref.glass.opacity(0.66), Ref.glass.opacity(0.30)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(LinearGradient(colors: [Ref.glassEdge.opacity(0.9),
                                                                      Ref.glassEdge.opacity(0.42)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing),
                                              lineWidth: 1)
                        }
                }
                .shadow(color: Ref.navy.opacity(0.10), radius: 10, x: 0, y: 5)
                .at(112,112,176,112)
            if let flight {
                SalisFlyingStar(flight: flight)
                    .frame(width:393,height:852).allowsHitTesting(false)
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
                Text("بكمل التمرين").labelStyle(17,.semibold,Ref.navy)
                    .frame(width:305,height:56).background(Ref.yellow,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(.plain).at(44,452,305,56)
            Button {
                confirmExit = false
                finishSession()
            } label: { Text("بطلع").labelStyle(17,.semibold,Color("Coral400")).frame(width:305,height:44).contentShape(Rectangle()) }
                .buttonStyle(.plain).at(44,518,305,44)
        }
    }
    private var gameHint:String {
        if vm.starting || !vm.ready { return "لحظة، نجهّز الصوت" }
        if vm.exercise.phase == .descending || vm.exercise.phase == .crest { return "شهيق مريح" }
        if vm.exercise.phase == .air { return "وصلت إشارة البداية، كمّل على راحتك" }
        if vm.exercise.phase == .verifying || vm.exercise.phase == .speaking {
            return "كمّل على راحتك"
        }
        if vm.exercise.phase == .retry { return "خذ وقتك" }
        return "نفس مريح، ثم الكلمة"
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
            Text("التمرين متوقف").labelStyle(22,.bold).at(40,370,313,32)
            // Only when the sound fails: say why under the title.
            if let error = vm.error {
                Text(error)
                    .labelStyle(15,.regular,Ref.secondary)
                    .multilineTextAlignment(.center)
                    .at(40,404,313,40)
            }
            Button { start() } label: {
                Text("تمرين جديد").labelStyle(17,.semibold,Ref.navy)
                    .frame(width:305,height:56).background(Ref.yellow,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(.plain).at(44,vm.error == nil ? 422 : 460,305,56)
            Button {
                finishSession()
            } label: { Text("إنهاء").labelStyle(17,.semibold).frame(width:305,height:44).contentShape(Rectangle()) }
                .buttonStyle(.plain).at(44,vm.error == nil ? 488 : 526,305,44)
        }
    }
    private var resultPage: some View {
        ZStack {
            Ref.page
            Text("نتيجة التمرين").labelStyle(17,.semibold).at(70,64,253,40)
            round("xmark",label:"إغلاق",x:333,y:64) { leave() }
            SalisResultStars(earned: result)
                .at(36,96,320,320)
            Text("أحسنت").labelStyle(34,.bold).at(20,368,353,42)
            Text("واصل التدريب على الاستراتيجية.").labelStyle(15,.regular,Ref.secondary)
                .at(20,412,353,28)
            box(20,468,353,112,Ref.inner,16,border:true)
            Rectangle().fill(Ref.border).at(196,492,1,64)
            VStack(spacing:4) {
                Image(systemName:result > 0 ? "star.fill" : "star")
                    .labelStyle(16,.semibold,result > 0 ? Ref.yellow : Ref.tertiary)
                    .frame(width:32,height:32).background(Ref.control,in:Circle())
                Text(arabic(result)).labelStyle(22,.bold)
                Text("نجوم مكتسبة").labelStyle(13,.regular,Ref.secondary)
            }.at(207,480,154,88)
            VStack(spacing:4) {
                Image(systemName:"checkmark").labelStyle(16,.semibold,Ref.orange)
                    .frame(width:32,height:32).background(Ref.control,in:Circle())
                Text(arabic(result)+"/٥").labelStyle(22,.bold)
                Text("التقدم").labelStyle(13,.regular,Ref.secondary)
            }.at(32,480,154,88)
            cta("كيف كانت تجربتك؟",y:700) { page = .review }
            cta(result == 5 ? "الكلمة التالية" : "العب مرة ثانية",y:764,primary:false) { start() }
        }
    }
    private var review: some View {
        ZStack {
            Ref.page
            Text("هضبة الكلمات").labelStyle(15,.semibold)
                .frame(width:144,height:32).background(Ref.inner,in:Capsule())
                .overlay(Capsule().strokeBorder(Ref.border,lineWidth:1)).at(20,70,144,32)
            Button("تخطّي") { leave() }.labelStyle(15,.semibold).buttonStyle(.plain).at(309,64,64,44)
            rightText("كيف كانت التجربة؟",20,120,353,36,size:22,weight:.bold)
            rightText("ركّز على تطبيق الاستراتيجية، لا طلاقة الكلام.",20,162,353,24,size:13,color:Ref.secondary)
            box(0,204,393,648,Ref.panel,28)
            box(20,220,353,136,Ref.card)
            rightText("هل طبّقت الاستراتيجية؟",40,232,313,28,weight:.semibold)
            rightText("البدء السهل والتلامس الخفيف",40,262,313,24,size:13,color:Ref.tertiary)
            choice("نعم",selected:strategy=="نعم",x:200,y:292,w:160,h:48){ strategy="نعم" }
            choice("ليس بعد",selected:strategy=="ليس بعد",x:32,y:292,w:160,h:48){ strategy="ليس بعد" }
            box(20,376,353,124,Ref.card)
            rightText("كيف شعرت أثناء التمرين؟",40,388,313,28,weight:.semibold)
            choice("مريح",selected:comfort=="مريح",x:256,y:424,w:104,h:56){ comfort="مريح" }
            choice("مناسب",selected:comfort=="مناسب",x:144,y:424,w:108,h:56){ comfort="مناسب" }
            choice("احتجت جهدًا",selected:comfort=="احتجت جهدًا",x:32,y:424,w:104,h:56){ comfort="احتجت جهدًا" }
            cta("احفظ وكمّل",y:768) {
                lastStrategy=strategy ?? "";lastComfort=comfort ?? "";leave()
            }
        }
    }
    private func choice(_ title:String,selected:Bool,x:CGFloat,y:CGFloat,w:CGFloat,h:CGFloat,
                        action:@escaping()->Void) -> some View {
        Button(action:action) {
            Text(title).labelStyle(17,.semibold,selected ? .white : Ref.text)
                .frame(width:w,height:h)
                .background(selected ? Ref.selected : Ref.panel,in:RoundedRectangle(cornerRadius:16))
                .overlay {
                    RoundedRectangle(cornerRadius:16)
                        .strokeBorder(selected ? Ref.orange : Ref.border,lineWidth:1)
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
        }.buttonStyle(.plain).at(x,y,w,h).accessibilityAddTraits(selected ? .isSelected : [])
    }
    private var tutorialPage: some View {
        ZStack {
            Ref.navy.opacity(0.65)
            box(16,68,361,712,Ref.surface,24,border:true)
            round("xmark",label:"إغلاق شرح اللعبة",x:32,y:88) { player?.pause(); tutorial=false }
            Text("شرح اللعبة").labelStyle(15,.semibold)
                .frame(width:93,height:40).background(Ref.control,in:Capsule()).at(268,88,93,40)
            if let player {
                VideoPlayer(player:player).at(32,148,329,348)
            } else {
                ZStack {
                    Ref.bg
                    ExactLandscape(position:0.25,completed:0,showHint:false,hint:"",compact:true)
                    VStack(spacing:8) {
                        Image(systemName:"play.slash").labelStyle(28,.semibold,Ref.navy)
                            .frame(width:64,height:64).background(Ref.yellow,in:Circle())
                        Text("الفيديو غير متاح بعد").labelStyle(13,.semibold)
                            .padding(8).background(Ref.inner,in:Capsule())
                    }
                }.at(32,148,329,348)
            }
            box(32,512,329,156,Ref.card,16,border:true)
            rightText("التعليمات:",48,526,297,24,size:13,weight:.semibold,color:Ref.orange)
            rightText("هضبة الكلمات · البدء السهل للصوت",48,552,297,24,size:17,weight:.semibold)
            rightText("نفس مريح، ثم قل الكلمة بهدوء.\nعند نزول العصفور خذ راحتك واستعد للجبل التالي.\nتقدر توقف في أي وقت.",48,580,297,76,size:15,color:Ref.secondary)
            Button { if let player { player.seek(to:.zero); player.play() } } label: {
                Image(systemName:"arrow.counterclockwise").labelStyle(20,.semibold)
                    .frame(width:56,height:56).background(Ref.control,in:Circle())
            }.disabled(player == nil).buttonStyle(.plain).at(124,696,56,56)
            Button { player?.pause(); tutorial=false } label: {
                Image(systemName:"arrow.left").labelStyle(24,.semibold,Ref.navy)
                    .frame(width:64,height:64).background(Ref.yellow,in:Circle())
            }.buttonStyle(.plain).at(196,692,64,64).accessibilityLabel("كمّل")
        }
    }
    private func openTutorial() {
        if let url=Bundle.main.url(forResource:"SalisEasyOnsetTutorial",withExtension:"mp4") { player=AVPlayer(url:url) }
        else { player=nil }
        tutorial=true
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
        page = .result
        paused = false
        resetRewardDisplay()
        if result == 5 { vm.advancePracticeWord() }
        vm.stop()
    }

    private func start() {
        player?.pause(); tutorial=false; paused=false; result=0; strategy=nil; comfort=nil
        resetRewardDisplay(); vm.stop(); page = .game; vm.start()
    }
    private func pause() {
        pauseCount=count; pausePosition=vm.exercise.position; pauseWord=vm.exercise.word
        paused=true; flight=nil; shownCount=pauseCount; badgePulse=false; vm.stop()
    }
    private func leave() { resetRewardDisplay(); vm.stop(); page = .intro }
    private func arabic(_ n:Int)->String { String(n).map{ ch in ch.wholeNumberValue.map{["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"][$0]} ?? String(ch) }.joined() }
}


// Actual earned count, not a static illustration. The medal itself is the
// supplied Salis artwork with only the three baked-in stars removed.
private struct SalisResultStars: View {
    let earned: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = 0
    private var total: Int { min(5, max(0, earned)) }

    // Preserve the original large central star and two upper side stars.
    // The two smaller lower stars complete the five-mountain sequence.
    private let slots: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (160, 160, 72), (262, 128, 39), (58, 128, 39),
        (268, 214, 29), (52, 214, 29)
    ]

    var body: some View {
        ZStack {
            Image("ExactResultBackdrop").resizable().scaledToFit()
                .frame(width:320,height:320)
                .accessibilityHidden(true)
            ForEach(0..<5,id:\.self) { i in
                let slot = slots[i]
                let collected = i < (reduceMotion ? total : revealed)
                Image(systemName: collected ? "star.fill" : "star")
                    .font(.system(size:slot.size,weight:collected ? .regular : .light))
                    .foregroundStyle(collected ? Ref.yellow : Ref.tertiary.opacity(0.42))
                    .scaleEffect(collected ? 1 : 0.92)
                    .position(x:slot.x,y:slot.y)
                    .accessibilityHidden(true)
            }
        }
        .frame(width:320,height:320)
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("النجوم المكتسبة")
        .accessibilityValue("\(total) من ٥")
        .task(id: total) {
            // Display-only animation. No scoring or microphone calls.
            revealed = reduceMotion ? total : 0
            guard !reduceMotion, total > 0 else { return }
            for n in 1...total {
                do { try await Task.sleep(nanoseconds: 135_000_000) }
                catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response:0.32,dampingFraction:0.68)) { revealed = n }
            }
        }
    }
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

