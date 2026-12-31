//
//  CarGameViewModel.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import SwiftUI

@MainActor
@Observable
final class CarGameViewModel {

    private(set) var sentences: [GameSentence] = []
    private(set) var sentenceIndex = 0
    var sentenceCount: Int { sentences.count }
    var sentenceIDs: [String] { sentences.map(\.id) }

    private(set) var layout = RoadLayout()
    var words: [String] { layout.words }
    var wordEnds: [CGFloat] { layout.wordEnds }
    var wordStarts: [CGFloat] { layout.wordStarts }
    var bumps: [CGFloat] { layout.bumps }
    var bumpAfterWord: [Int] { layout.bumpAfterWord }
    var total: CGFloat { layout.total }

    var detector = BreathOnsetDetector()
    var state: CarState = .idle
    var travelled: CGFloat = 0
    var nextBump = 0
    var breathProgress = 0.0
    var hint: String?
    var message: String?
    var results: [OnsetResult] = []

    var recognitionOn = false
    var heard = ""
    var speechStatus = ""

    var liveDB = -120.0
    var floorDB = -60.0
    var voiceDB: Double { floorDB + detector.tuning.voicedMarginDB }
    var hiMargin = 0.0
    var periodicity = 0.0
    var zcr = 0.0
    var classText = "ساكت"
    var readingsCount = 0
    var isMoving = false
    var isPaused = false
    var points = 0
    private(set) var rewardTick = 0
    private(set) var speakNudge = 0
    private(set) var stalledWord: String?
    @ObservationIgnored private var stallTime = 0.0
    @ObservationIgnored private var stallTravelled: CGFloat = -1
    @ObservationIgnored private var talkedAtBump = 0.0
    @ObservationIgnored private var idleAtBump = 0.0
    @ObservationIgnored private var arrivedAt = Date.distantPast
    @ObservationIgnored private var breathHeld = 0.0
    @ObservationIgnored private var breathGapAtBump = 0.0
    @ObservationIgnored private var muteUntil = Date.distantPast
    @ObservationIgnored private var lastNudge = Date.distantPast
    private(set) var rewardCount = 0
    var debugHold = false
    var debugBreath = false
    private(set) var userRecordings: [String: URL] = [:]

    @ObservationIgnored private let monitor = AudioFeatureMonitor()
    @ObservationIgnored private let sink: SpeechAudioSink
    @ObservationIgnored private let speech: SpeechMatcher
    @ObservationIgnored private var listenTask: Task<Void, Never>?
    @ObservationIgnored private var loopTask: Task<Void, Never>?
    @ObservationIgnored private var awaitingOnset = false
    @ObservationIgnored private var debugBreathTime = 0.0
    @ObservationIgnored private var consumed = 0
    @ObservationIgnored private var lastTokens: [String] = []
    @ObservationIgnored private var voicedAccum = 0.0
    private(set) var countdownLeft = 0.0
    var countdownNumber: Int? { countdownLeft > 0 ? Int(countdownLeft.rounded(.up)) : nil }
    @ObservationIgnored private var tokensEverArrived = false
    @ObservationIgnored var onStarEarned: (() -> Void)?

    init() {
        let s = SpeechAudioSink()
        sink = s
        speech = SpeechMatcher(sink: s)
        pickSentences()
    }

    var selectedSentenceID: String? = nil
    var isSingleSentence: Bool { selectedSentenceID != nil }

    private func pickSentences() {
        if let id = selectedSentenceID, let one = GameSentence.pool.first(where: { $0.id == id }) {
            sentences = [one]
        } else {
            sentences = Array(GameSentence.pool.shuffled().prefix(CarTuning.sentencesPerGame))
        }
        sentenceIndex = 0
        layout = RoadLayout(phrases: sentences[0].phrases)
    }

    var reachedCount: Int { wordEnds.filter { $0 <= travelled + 0.5 }.count }
    var currentWordIndex: Int? { words.indices.contains(reachedCount) ? reachedCount : nil }

    var progress: Double {
        guard sentenceCount > 0 else { return 0 }
        let within = total > 0 ? Double(travelled / total) : 0
        return min((Double(sentenceIndex) + within) / Double(sentenceCount), 1)
    }
    var totalBumps: Int { sentences.reduce(0) { $0 + $1.phrases.count } }
    var isRunning: Bool { state != .idle && state != .finished }

    func startGame() async {
        guard !isRunning else { return }
        guard await monitor.requestPermission() else {
            message = "الميكروفون مقفل. فعّله من إعدادات الجوال."
            return
        }
        let speechReady = await speech.prepare()
        do {
            let stream = try monitor.start(sink: sink)
            reset()
            recognitionOn = speechReady
            if !speechReady {
                message = "التعرف على الكلام غير متاح، نستخدم الوضع الزمني بدل ما نتحقق من الكلمة."
            }
            state = .calibrating
            countdownLeft = 3
            hint = "خلّك هادي لحظة… نقيس هدوء المكان"
            listenTask = Task { [weak self] in
                for await frame in stream { self?.handle(frame) }
            }
            if speechReady { beginSpeech() }
            startLoop()
        } catch {
            message = "تعذّر تشغيل الميكروفون: \(error.localizedDescription)"
        }
    }

    private func beginSpeech() {
        speech.onTokens = { [weak self] tokens in self?.handleTokens(tokens) }
        speech.onReset = { [weak self] in self?.consumed = 0; self?.lastTokens = [] }
        speech.onStatus = { [weak self] text in self?.speechStatus = text }
        let all = sentences.flatMap { $0.phrases }.flatMap { $0.split(separator: " ").map { String($0) } }
        speech.begin(contextualWords: all)
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
        if !paused { consumed = lastTokens.count }
    }

    func stop() {
        endRecording()
        listenTask?.cancel(); loopTask?.cancel()
        listenTask = nil; loopTask = nil
        speech.stop()
        monitor.stop()
        if state != .finished { state = .idle }
    }

    func restart() async {
        stop()
        await startGame()
    }

    private func recordingURL(for id: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("salis_user_\(id).m4a")
    }

    private func beginRecording(index: Int) {
        guard sentences.indices.contains(index) else { return }
        let id = sentences[index].id
        let url = recordingURL(for: id)
        try? FileManager.default.removeItem(at: url)
        sink.startRecording(to: url)
        userRecordings[id] = url
    }

    private func endRecording() {
        sink.stopRecording()
    }

    func clearRecordings() {
        sink.stopRecording()
        for url in userRecordings.values { try? FileManager.default.removeItem(at: url) }
        userRecordings = [:]
    }

    private func reset() {
        clearRecordings()
        detector.restart()
        pickSentences()
        travelled = 0; nextBump = 0; breathProgress = 0
        hint = nil; message = nil; readingsCount = 0
        isPaused = false; points = 0; rewardCount = 0
        results = []; awaitingOnset = false; debugBreathTime = 0; isMoving = false
        heard = ""; consumed = 0; lastTokens = []
        speechStatus = ""; voicedAccum = 0; tokensEverArrived = false
        recognitionOn = false
        countdownLeft = 0
    }

    private func handle(_ frame: FrameFeatures) {
        guard !isPaused else { return }
        guard Date.now >= muteUntil else { return }
        let events = detector.process(frame)
        readingsCount += 1
        liveDB = detector.smoothedDB
        floorDB = detector.noiseFloor
        periodicity = frame.periodicity
        zcr = frame.zcr
        hiMargin = detector.hiMargin
        switch detector.soundClass {
        case .voiced:  classText = "صوت"
        case .breath:  classText = "نفَس"
        case .silence: classText = "ساكت"
        }
        for e in events { apply(e) }
    }

    private func apply(_ event: OnsetEvent) {
        switch event {
        case .breathCompleted:
            break
        case .voiceOnset(let info):
            if awaitingOnset { evaluate(info) }
        case .voiceEnded(let seconds):
            if recognitionOn {
                evaluateTokens(allowLast: true)
            } else {
                completeSpokenWord(segmentSeconds: seconds)
            }
        }
    }

    private func handleTokens(_ tokens: [String]) {
        guard !isPaused else { return }
        lastTokens = tokens
        if tokens.count < consumed { consumed = 0 }
        if !tokens.isEmpty { tokensEverArrived = true }
        heard = tokens.joined(separator: " ")
        evaluateTokens(allowLast: !detector.speakingNow)
    }

    private func evaluateTokens(allowLast: Bool) {
        guard recognitionOn, state == .driving else { return }
        let tokens = lastTokens
        let limit = allowLast ? tokens.count : tokens.count - 1

        var idx = min(consumed, tokens.count)
        while let wi = currentWordIndex, idx < limit {
            if nextBump < bumps.count, travelled >= bumps[nextBump] { break }
            guard let hit = (idx..<limit).first(where: {
                ArabicWordMatcher.matches(target: words[wi], heard: tokens[$0])
            }) else { break }
            idx = hit + 1
            consumed = idx
            accept(wi)
        }
    }

    private func accept(_ wordIndex: Int) {
        hint = nil
        withAnimation(.easeInOut(duration: 0.6)) { travelled = wordEnds[wordIndex] }
    }

    private func completeSpokenWord(segmentSeconds: Double) {
        guard state == .driving, segmentSeconds >= 0.15, let i = currentWordIndex else { return }
        let fraction = (travelled - wordStarts[i]) / (wordEnds[i] - wordStarts[i])
        if fraction >= CarTuning.snapFraction {
            withAnimation(.easeOut(duration: 0.25)) { travelled = wordEnds[i] }
        }
    }

    private func evaluate(_ info: OnsetInfo) {
        awaitingOnset = false
        let idx = (bumpAfterWord[max(nextBump - 1, 0)]) + 1
        let word = words.indices.contains(idx) ? words[idx] : ""
        results.append(OnsetResult(word: word, connected: info.connectedToBreath, gentle: info.gentle))

        switch (info.connectedToBreath, info.gentle) {
        case (true, true):   hint = "ممتاز! ربطت الكلام بالنفَس وبدأت بنعومة 🌟"
        case (true, false):  hint = "ربطت الكلام بالنفَس 👏 جرّب تبدأ الصوت أنعم"
        case (false, true):  hint = "بداية ناعمة 👏 جرّب تكمل مباشرة مع النفَس"
        case (false, false): hint = "محاولة حلوة: نفَس، وصوت هادي يطلع معه"
        }
    }

    private func startLoop() {
        loopTask?.cancel()
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                self?.tick(1.0 / 30.0)
            }
        }
    }

    private func nudge() {
        lastNudge = .now
        idleAtBump = 0
        talkedAtBump = 0
        muteUntil = Date.now.addingTimeInterval(1.0)
        speakNudge += 1
    }

    private func tick(_ dt: Double) {
        guard !isPaused else { return }
        let talking = detector.speakingNow || debugHold
        let moving = detector.voicedNow || debugHold
        let breathing = detector.soundClass == .breath || debugBreath
        isMoving = moving

        if state != .driving {
            stalledWord = nil
            stallTime = 0
            stallTravelled = -1
        }

        switch state {
        case .calibrating:
            if countdownLeft > 0 { countdownLeft = max(0, countdownLeft - dt) }
            if !detector.isCalibrating && countdownLeft <= 0 {
                state = .driving
                hint = nil
                beginRecording(index: sentenceIndex)
            }

        case .driving:
            if recognitionOn {
                if hint == nil, !awaitingOnset, let wi = currentWordIndex {
                    hint = "قل: «\(words[wi])»"
                }
                if travelled != stallTravelled {
                    stallTravelled = travelled
                    stallTime = 0
                    stalledWord = nil
                } else if let wi = currentWordIndex {
                    stallTime += dt
                    if stallTime >= 5 {
                        stalledWord = words[wi]
                        if Date.now.timeIntervalSince(lastNudge) > 2.0 { nudge() }
                    }
                }
            } else {
                if moving {
                    travelled += CarTuning.speed * CGFloat(dt)
                    if !awaitingOnset { hint = nil }
                } else if hint == nil && !awaitingOnset {
                    hint = "تكلّم عشان تتحرك السيارة"
                }
            }
            if nextBump < bumps.count, travelled >= bumps[nextBump] {
                travelled = bumps[nextBump]
                state = .atBump
                arrivedAt = .now
                breathHeld = 0
                breathGapAtBump = 0
                idleAtBump = 0
                talkedAtBump = 0
                breathProgress = 0
                debugBreathTime = 0
                consumed = lastTokens.count
                hint = nextBump == 0 ? "خذ شهيق، ثم زفير هادي مسموع قبل ما تبدأ الجملة 🌬️" : "مطب! شهيق، ثم زفير هادي مسموع 🌬️"
            } else if travelled >= total {
                travelled = total
                completeSentence()
            }

        case .atBump:
            if debugBreath {
                debugBreathTime += dt
                if debugBreathTime >= detector.tuning.minBreathSeconds { passBump(); return }
            } else {
                debugBreathTime = 0
            }

            // لازم زفير حقيقي يبدأ ويكمل وهو واقف عند المطب
            if breathing {
                breathHeld += dt
                breathGapAtBump = 0
            } else {
                breathGapAtBump += dt
                if breathGapAtBump > 0.2 { breathHeld = 0 }
            }
            if breathHeld >= detector.tuning.minBreathSeconds { passBump(); return }

            let run = max(breathHeld, debugBreathTime)
            breathProgress = min(run / detector.tuning.minBreathSeconds, 1)

            if talking && !breathing {
                hint = "خذ راحتك، ركّز على الشهيق ثم الزفير 🌬️"
                idleAtBump = 0
                if Date.now.timeIntervalSince(arrivedAt) > 1.2 {
                    talkedAtBump += dt
                }
                if talkedAtBump >= 0.6, Date.now.timeIntervalSince(lastNudge) > 2.0 {
                    nudge()
                }
            } else if breathing {
                talkedAtBump = 0
                idleAtBump = 0
                hint = "حلو، كمّل الزفير 🌬️"
            } else {
                talkedAtBump = 0
                hint = "ازفر زفير هادي، يكفي أنه ينسمع"
                idleAtBump += dt
                if idleAtBump >= 6 {
                    nudge()
                }
            }

        case .idle, .sentenceDone, .finished:
            break
        }
    }

    private func passBump() {
        let target = bumps[nextBump] + CarTuning.bumpGap
        nextBump += 1
        breathProgress = 0
        awaitingOnset = true
        if recognitionOn { beginSpeech() } else { consumed = lastTokens.count }
        hint = "كمّل الجملة مباشرة مع النفَس، وابدأ الصوت بنعومة"
        state = .driving
        withAnimation(.easeInOut(duration: 0.8)) { travelled = target }
    }

    private func completeSentence() {
        endRecording()
        state = .sentenceDone
        hint = "أحسنت! خلّصت الجملة \(sentenceIndex + 1) من \(sentences.count) 🎉"
        points += 1
        onStarEarned?()
        rewardCount = 1
        rewardTick += 1
        let wait = max(CarTuning.betweenSentences, Double(rewardCount) * 0.28 + 1.7)
        let finished = sentenceIndex
        let isLast = sentenceIndex + 1 >= sentences.count
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard let self, self.state == .sentenceDone, self.sentenceIndex == finished else { return }
            if isLast {
                self.finish()
            } else {
                self.startSentence(finished + 1)
            }
        }
    }

    private func startSentence(_ index: Int) {
        sentenceIndex = index
        layout = RoadLayout(phrases: sentences[index].phrases)
        travelled = 0; nextBump = 0; breathProgress = 0
        awaitingOnset = false
        if recognitionOn { beginSpeech() } else { consumed = lastTokens.count }
        hint = nil
        state = .driving
        beginRecording(index: index)
    }

    private func finish() {
        stop()
        state = .finished
        hint = "خلّصت الجمل الثلاث! أحسنت 🎉"
    }

    #if DEBUG
    func debugStart() {
        reset()
        state = .driving
        hint = "تكلّم عشان تتحرك السيارة"
        startLoop()
    }
    #endif
}
