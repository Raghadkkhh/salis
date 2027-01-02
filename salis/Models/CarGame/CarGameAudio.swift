//
//  CarGameAudio.swift
//  salis
//
//  Created by Raghad Alsnaie on 23/12/2026.
//

import AVFoundation
import Foundation
import Observation
import Speech

nonisolated struct FrameFeatures: Sendable {
    var db: Double
    var hiDB: Double
    var zcr: Double
    var periodicity: Double
    var dt: Double
}

nonisolated final class FeatureExtractor: @unchecked Sendable {
    private let lock = NSLock()
    private var rawTail: [Float] = []
    private var dec: [Float] = []

    private let window = 480
    private let hop = 240

    func push(_ samples: [Float], sampleRate: Double) -> [FrameFeatures] {
        lock.lock(); defer { lock.unlock() }
        guard sampleRate > 0 else { return [] }

        let factor = max(1, Int((sampleRate / 12000).rounded()))
        let rate = sampleRate / Double(factor)
        let all = rawTail + samples
        let groups = all.count / factor
        for g in 0..<groups {
            var s: Float = 0
            for k in 0..<factor { s += all[g * factor + k] }
            dec.append(s / Float(factor))
        }
        rawTail = Array(all[(groups * factor)...])

        var frames: [FrameFeatures] = []
        var start = 0
        while start + window <= dec.count {
            frames.append(features(start: start, rate: rate))
            start += hop
        }
        dec.removeFirst(start)
        return frames
    }

    private func features(start: Int, rate: Double) -> FrameFeatures {
        let n = window
        var x = Array(dec[start..<(start + n)])

        let mean = x.reduce(0, +) / Float(n)
        for i in 0..<n { x[i] -= mean }

        var tail: Float = 0
        for i in (n - hop)..<n { tail += x[i] * x[i] }
        let rms = (tail / Float(hop)).squareRoot()
        let db = max(20 * log10(Double(max(rms, 1e-7))), -120)

        var hiSum: Float = 0
        for i in (n - hop)..<n {
            let d = x[i] - x[i - 1]
            hiSum += d * d
        }
        let hiRms = (hiSum / Float(hop)).squareRoot()
        let hiDB = max(20 * log10(Double(max(hiRms, 1e-7))), -120)

        var z = [Float](repeating: 0, count: n)
        var y: Float = 0
        for i in 1..<n {
            y = x[i] - x[i - 1] + 0.97 * y
            z[i] = y
        }

        var prefix = [Float](repeating: 0, count: n + 1)
        for i in 0..<n { prefix[i + 1] = prefix[i] + z[i] * z[i] }

        var crossings = 0
        var prev = z[0]
        for i in 1..<n {
            let v = z[i]
            if abs(v) < 1e-6 { continue }
            if (v > 0) != (prev > 0) && abs(prev) >= 1e-6 { crossings += 1 }
            prev = v
        }
        let zcr = Double(crossings) / Double(n - 1)

        var best: Float = 0
        if prefix[n] > 1e-9 {
            let minLag = max(Int(rate / 400), 2)
            let maxLag = min(Int(rate / 70), n / 2)
            if minLag < maxLag {
                var r = [Float](repeating: 0, count: maxLag + 1)
                for lag in 1...maxLag {
                    var num: Float = 0
                    for i in 0..<(n - lag) { num += z[i] * z[i + lag] }
                    let den = (prefix[n - lag] * (prefix[n] - prefix[lag])).squareRoot()
                    r[lag] = den > 1e-9 ? num / den : 0
                }
                var searchFrom = maxLag + 1
                if let firstNegative = (1...maxLag).first(where: { r[$0] < 0 }) {
                    searchFrom = max(minLag, firstNegative)
                }
                if searchFrom <= maxLag {
                    for lag in searchFrom...maxLag { best = max(best, r[lag]) }
                }
            }
        }
        return FrameFeatures(db: db, hiDB: hiDB, zcr: zcr, periodicity: Double(max(best, 0)), dt: Double(hop) / rate)
    }
}

enum FeatureTap {

    @available(iOS 27.0, *)
    nonisolated static func makeSendableTap(
        extractor: FeatureExtractor,
        sink: SpeechAudioSink?,
        _ onFrame: @escaping @Sendable (FrameFeatures) -> Void
    ) -> @Sendable (AVReadOnlyAudioPCMBuffer, AVAudioTime) -> Void {
        return { buffer, _ in
            guard case .float(let channel) = buffer.channelData(0) else { return }
            var samples: [Float] = []
            samples.reserveCapacity(channel.count)
            for i in 0..<channel.count { samples.append(channel[i]) }
            sink?.append(samples, sampleRate: buffer.format.sampleRate)
            for f in extractor.push(samples, sampleRate: buffer.format.sampleRate) { onFrame(f) }
        }
    }

    nonisolated static func makeLegacyBlock(
        extractor: FeatureExtractor,
        sink: SpeechAudioSink?,
        _ onFrame: @escaping @Sendable (FrameFeatures) -> Void
    ) -> AVAudioNodeTapBlock {
        return { buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
            sink?.append(samples, sampleRate: buffer.format.sampleRate)
            for f in extractor.push(samples, sampleRate: buffer.format.sampleRate) { onFrame(f) }
        }
    }
}

@MainActor
final class AudioFeatureMonitor {
    private let engine = AVAudioEngine()
    private var continuation: AsyncStream<FrameFeatures>.Continuation?
    private(set) var isRunning = false

    func requestPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    func start(sink: SpeechAudioSink? = nil) throws -> AsyncStream<FrameFeatures> {
        stop()

        let session = AVAudioSession.sharedInstance()
        // playAndRecord (not record): with record only, iOS blocks the bump vibration
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
        // Haptics must still work while the mic records (iOS turns them off by default)
        try? session.setAllowHapticsAndSystemSoundsDuringRecording(true)
        try session.setActive(true)

        let (stream, continuation) = AsyncStream.makeStream(of: FrameFeatures.self)
        self.continuation = continuation
        let extractor = FeatureExtractor()

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        do {
            if #available(iOS 27.0, *) {
                let frames = AVAudioFrameCount(format.sampleRate * 0.11)
                try input.installAudioTap(
                    onBus: 0,
                    bufferSize: frames,
                    format: format,
                    tapProvider: FeatureTap.makeSendableTap(extractor: extractor, sink: sink) { continuation.yield($0) }
                )
            } else {
                input.installTap(
                    onBus: 0,
                    bufferSize: 2048,
                    format: format,
                    block: FeatureTap.makeLegacyBlock(extractor: extractor, sink: sink) { continuation.yield($0) }
                )
            }
            engine.prepare()
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            continuation.finish()
            self.continuation = nil
            throw error
        }

        isRunning = true
        return stream
    }

    func stop() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        continuation?.finish()
        continuation = nil
        isRunning = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

struct OnsetTuning {

    var voicedMarginDB = 4.0
    var voicedPeriodicity = 0.55
    var breathHiMarginDB = 3.0
    var breathHiStayMarginDB = 1.5
    var breathMaxPeriodicity = 0.45
    var breathMinZCR = 0.0
    var breathMinLevelMarginDB = 6.0
    var breathStayLevelMarginDB = 4.0

    var minBreathSeconds = 0.35
    var breathAfterVoiceGuard = 0.25
    var breathGapTolerance = 0.2

    var voiceDebounceSeconds = 0.06
    var voiceEndSeconds = 0.3
    var voiceGraceSeconds = 0.3

    var onsetWindowSeconds = 0.4
    var gentleRiseSeconds = 0.15
    var connectWindowSeconds = 0.6

    var calibrationSeconds = 1.5
    var smoothing = 0.5
}

enum SoundClass { case silence, breath, voiced }

struct OnsetInfo {
    let connectedToBreath: Bool
    let gapAfterBreath: Double?
    let riseSeconds: Double
    let gentle: Bool
}

enum OnsetEvent {
    case breathCompleted(seconds: Double)
    case voiceOnset(OnsetInfo)
    case voiceEnded(seconds: Double)
}

struct BreathOnsetDetector {
    var tuning = OnsetTuning()

    private(set) var isCalibrating = true
    private(set) var noiseFloor = -60.0
    private(set) var smoothedDB = -120.0
    private(set) var hiFloor = -90.0
    private(set) var hiSmoothed = -120.0
    var hiMargin: Double { hiSmoothed - hiFloor }
    private(set) var soundClass: SoundClass = .silence
    private(set) var breathRunSeconds = 0.0
    private(set) var last = FrameFeatures(db: -120, hiDB: -120, zcr: 0, periodicity: 0, dt: 0)

    var voicedThresholdDB: Double { noiseFloor + tuning.voicedMarginDB }
    var speakingNow: Bool { clock - lastVoicedTime <= tuning.voiceGraceSeconds }
    var voicedNow: Bool { clock - lastVoicedTime <= 0.12 }

    private var hasSmoothed = false
    private var clock = 0.0
    private var calibSum = 0.0, calibHiSum = 0.0, calibTime = 0.0

    private var breathGap = 0.0
    private var breathReported = false
    private var lastBreathTime: Double?
    private var voicedRun = 0.0
    private var voiceActive = false
    private var lastVoicedTime = -100.0
    private var voiceStart = 0.0
    private var onsetPending = false
    private var onsetFrames: [(t: Double, db: Double)] = []
    private var onsetConnected = false
    private var onsetGap: Double?
    private var recent: [(t: Double, db: Double)] = []

    mutating func restart() {
        let keep = tuning
        self = BreathOnsetDetector()
        tuning = keep
    }

    mutating func process(_ f: FrameFeatures) -> [OnsetEvent] {
        last = f
        if hasSmoothed {
            smoothedDB += tuning.smoothing * (f.db - smoothedDB)
            hiSmoothed += tuning.smoothing * (f.hiDB - hiSmoothed)
        } else {
            smoothedDB = f.db; hiSmoothed = f.hiDB; hasSmoothed = true
        }

        if isCalibrating {
            calibSum += f.db * f.dt
            calibHiSum += f.hiDB * f.dt
            calibTime += f.dt
            if calibTime >= tuning.calibrationSeconds {
                noiseFloor = calibSum / calibTime
                hiFloor = max(calibHiSum / calibTime, -95)
                isCalibrating = false
            }
            return []
        }

        clock += f.dt
        let level = smoothedDB
        var events: [OnsetEvent] = []

        let voiced = f.periodicity >= tuning.voicedPeriodicity && level >= voicedThresholdDB
        let tailOfSpeech = breathRunSeconds == 0 && clock - lastVoicedTime < tuning.breathAfterVoiceGuard
        let needed = breathRunSeconds > 0 ? tuning.breathHiStayMarginDB : tuning.breathHiMarginDB
        let levelNeeded = breathRunSeconds > 0 ? tuning.breathStayLevelMarginDB : tuning.breathMinLevelMarginDB
        let breath = !voiced
            && !tailOfSpeech
            && level >= noiseFloor + levelNeeded
            && f.periodicity < tuning.breathMaxPeriodicity
            && f.zcr >= tuning.breathMinZCR
            && hiMargin >= needed
        soundClass = voiced ? .voiced : (breath ? .breath : .silence)

        recent.append((clock, level))
        recent.removeAll { clock - $0.t > 0.5 }

        if breath {
            breathRunSeconds += f.dt
            breathGap = 0
            if breathRunSeconds >= tuning.minBreathSeconds {
                lastBreathTime = clock
                if !breathReported {
                    breathReported = true
                    events.append(.breathCompleted(seconds: breathRunSeconds))
                }
            }
        } else {
            breathGap += f.dt
            if breathGap > tuning.breathGapTolerance {
                breathRunSeconds = 0
                breathReported = false
            }
        }

        if voiced {
            voicedRun += f.dt
            lastVoicedTime = clock
        } else {
            voicedRun = 0
        }

        if !voiceActive && voicedRun >= tuning.voiceDebounceSeconds {
            voiceActive = true
            voiceStart = clock - voicedRun
            if let lb = lastBreathTime {
                onsetGap = max(voiceStart - lb, 0)
                onsetConnected = (onsetGap ?? 99) <= tuning.connectWindowSeconds
            } else {
                onsetGap = nil
                onsetConnected = false
            }
            onsetPending = true
            onsetFrames = recent.filter { $0.t >= voiceStart }
        } else if voiceActive && onsetPending {
            onsetFrames.append((clock, level))
        }

        if onsetPending && clock - voiceStart >= tuning.onsetWindowSeconds {
            events.append(.voiceOnset(evaluateOnset()))
        }

        if voiceActive && clock - lastVoicedTime >= tuning.voiceEndSeconds {
            voiceActive = false
            if onsetPending { events.append(.voiceOnset(evaluateOnset())) }
            events.append(.voiceEnded(seconds: max(lastVoicedTime - voiceStart, 0)))
        }
        return events
    }

    private mutating func evaluateOnset() -> OnsetInfo {
        onsetPending = false
        let peak = onsetFrames.map(\.db).max() ?? smoothedDB
        let target = peak - 3
        let reachedAt = onsetFrames.first(where: { $0.db >= target })?.t ?? voiceStart
        let rise = max(reachedAt - voiceStart, 0)
        return OnsetInfo(connectedToBreath: onsetConnected,
                         gapAfterBreath: onsetGap,
                         riseSeconds: rise,
                         gentle: rise >= tuning.gentleRiseSeconds)
    }
}

enum ArabicWordMatcher {

    static func normalize(_ text: String) -> String {
        var result = ""
        for scalar in text.unicodeScalars {
            let v = scalar.value
            if (0x064B...0x065F).contains(v) || v == 0x0670 || v == 0x0640 { continue }
            var c = Character(scalar)
            switch c {
            case "أ", "إ", "آ", "ٱ": c = "ا"
            case "ى", "ئ":           c = "ي"
            case "ة":                c = "ه"
            case "ؤ":                c = "و"
            default: break
            }
            guard c.isLetter else { continue }
            if result.last == c { continue }
            result.append(c)
        }
        return result
    }

    static func matches(target: String, heard: String) -> Bool {
        let t = normalize(target), h = normalize(heard)
        guard !t.isEmpty, !h.isEmpty else { return false }
        if t == h { return true }
        if t.count >= 3 && h.contains(t) { return true }
        if t.hasPrefix("ال"), t.count >= 5, String(t.dropFirst(2)) == h { return true }
        let allowed = t.count <= 3 ? 0 : (t.count <= 5 ? 1 : 2)
        guard allowed > 0, h.count >= t.count, h.count - t.count <= allowed else { return false }
        return distance(Array(t), Array(h)) <= allowed
    }

    private static func distance(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        for i in 1...a.count {
            var cur = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            prev = cur
        }
        return prev[b.count]
    }
}

nonisolated final class SpeechAudioSink: @unchecked Sendable {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recordURL: URL?
    private var recordFile: AVAudioFile?

    func setRequest(_ newRequest: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock(); request = newRequest; lock.unlock()
    }

    func startRecording(to url: URL) {
        lock.lock()
        recordFile = nil
        recordURL = url
        lock.unlock()
    }

    func stopRecording() {
        lock.lock()
        recordFile = nil
        recordURL = nil
        lock.unlock()
    }

    func append(_ samples: [Float], sampleRate: Double) {
        lock.lock()
        let req = request
        let wantsRecording = recordURL != nil || recordFile != nil
        lock.unlock()
        guard !samples.isEmpty, req != nil || wantsRecording,
              let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate,
                                         channels: 1, interleaved: false),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            if let base = src.baseAddress { channel.update(from: base, count: samples.count) }
        }

        lock.lock()
        if recordFile == nil, let url = recordURL {
            recordFile = try? AVAudioFile(
                forWriting: url,
                settings: [
                    AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                    AVSampleRateKey: sampleRate,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderBitRateKey: 64000
                ]
            )
            recordURL = nil
        }
        if let file = recordFile { try? file.write(from: buffer) }
        lock.unlock()

        req?.append(buffer)
    }
}

nonisolated enum SpeechSupport {

    static func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    static func startTask(
        recognizer: SFSpeechRecognizer,
        request: SFSpeechAudioBufferRecognitionRequest,
        onResult: @escaping @Sendable (_ text: String?, _ isFinal: Bool, _ errorCode: Int?, _ errorText: String?) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let ns = error as NSError?
            onResult(result?.bestTranscription.formattedString, result?.isFinal ?? false,
                     ns?.code, ns?.localizedDescription)
        }
    }
}

@MainActor
final class SpeechMatcher {
    var onTokens: (([String]) -> Void)?
    var onReset: (() -> Void)?
    var onStatus: ((String) -> Void)?

    private let sink: SpeechAudioSink
    private var recognizer: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var contextual: [String] = []
    private var running = false
    private var generation = 0
    private var failureCount = 0
    private var forceServer = false

    init(sink: SpeechAudioSink) { self.sink = sink }

    func prepare() async -> Bool {
        guard await SpeechSupport.requestAuthorization() else { return false }
        guard let r = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA")), r.isAvailable else { return false }
        recognizer = r
        return true
    }

    func begin(contextualWords: [String]) {
        contextual = contextualWords
        running = true
        newTask()
    }

    func stop() {
        running = false
        generation += 1
        sink.setRequest(nil)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
    }

    private func newTask() {
        guard running, let recognizer else { return }
        generation += 1
        let gen = generation

        request?.endAudio()
        task?.cancel()

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = false
        req.contextualStrings = contextual
        let onDevice = recognizer.supportsOnDeviceRecognition && !forceServer
        req.requiresOnDeviceRecognition = onDevice
        onStatus?(onDevice ? "يستمع (على الجهاز)" : "يستمع (عبر الإنترنت)")
        request = req
        sink.setRequest(req)
        onReset?()

        task = SpeechSupport.startTask(recognizer: recognizer, request: req) { [self] text, isFinal, code, errorText in
            Task { @MainActor in
                self.handle(gen: gen, text: text, isFinal: isFinal, errorCode: code, errorText: errorText)
            }
        }
    }

    private static let benignCodes: Set<Int> = [1110, 216, 203, 301]

    private func handle(gen: Int, text: String?, isFinal: Bool, errorCode: Int?, errorText: String?) {
        guard gen == generation, running else { return }
        if let text, !text.isEmpty {
            failureCount = 0
            onStatus?("سمع نص ✓")
            onTokens?(text.split(whereSeparator: { $0.isWhitespace }).map(String.init))
        }
        if let code = errorCode, !Self.benignCodes.contains(code) {
            failureCount += 1
            onStatus?("خطأ \(code): \(errorText ?? "")")
            if failureCount >= 2 { forceServer = true }
        }
        if isFinal || errorCode != nil {
            Task {
                try? await Task.sleep(for: .milliseconds(400))
                if self.running && gen == self.generation { self.newTask() }
            }
        }
    }
}

@MainActor
@Observable
final class ModelAudioPlayer {
    var currentResource: String?
    var isPlaying = false
    var progress: Double = 0

    private var player: AVAudioPlayer?
    private var trackingTask: Task<Void, Never>?

    func isAvailable(_ resource: String) -> Bool {
        Bundle.main.url(forResource: resource, withExtension: "m4a") != nil
    }

    func isPlaying(_ key: String) -> Bool {
        currentResource == key && isPlaying
    }

    func progress(for key: String) -> Double {
        currentResource == key ? progress : 0
    }

    func toggle(resource: String) {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "m4a") else { return }
        toggle(key: resource, url: url)
    }

    func toggle(key: String, url: URL) {
        if currentResource == key, let player {
            if player.isPlaying {
                player.pause()
                isPlaying = false
                trackingTask?.cancel()
            } else {
                resume(player)
            }
            return
        }
        stop()
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.prepareToPlay()
        player = p
        currentResource = key
        resume(p)
    }

    func stop() {
        trackingTask?.cancel()
        trackingTask = nil
        player?.stop()
        player = nil
        currentResource = nil
        isPlaying = false
        progress = 0
    }

    private func resume(_ player: AVAudioPlayer) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
        if player.currentTime >= player.duration { player.currentTime = 0 }
        player.play()
        isPlaying = true
        track()
    }

    private func track() {
        trackingTask?.cancel()
        trackingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard let self, let player = self.player else { return }
                self.progress = player.duration > 0 ? player.currentTime / player.duration : 0
                if !player.isPlaying {
                    self.isPlaying = false
                    if self.progress >= 0.98 { self.progress = 0 }
                    return
                }
            }
        }
    }
}
