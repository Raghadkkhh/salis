//
//  Untitled.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//


import Foundation
import AVFoundation

private final class MountainCaptureWorker: @unchecked Sendable {
    let gate = MountainSignalGate()
}

// Captures the same microphone samples for local comparison, independently of
// the speech detector. Bounded queue; incomplete recordings are discarded.
nonisolated private final class MountainComparisonRecorder: @unchecked Sendable {
    private let queue = DispatchQueue(label: "salis.mountain.comparison", qos: .utility)
    private let slots = DispatchSemaphore(value: 64)
    private let format: AVAudioFormat
    private let url: URL
    private var file: AVAudioFile?
    private let overflow = DispatchSemaphore(value: 0)
    private var failed = false
    private let onFinished: @Sendable (URL?) -> Void
    private var closed = false

    init?(url: URL, sampleRate: Double, onFinished: @escaping @Sendable (URL?) -> Void) {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let file = try? AVAudioFile(forWriting: url, settings: format.settings,
                                          commonFormat: .pcmFormatFloat32, interleaved: false) else {
            return nil
        }
        self.format = format
        self.file = file
        self.url = url
        self.onFinished = onFinished
    }

    func append(_ samples: [Float]) {
        guard slots.wait(timeout: .now()) == .success else {
            overflow.signal()
            return
        }
        queue.async { [self] in
            defer { slots.signal() }
            guard let file, !failed, !closed else { return }
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                                frameCapacity: AVAudioFrameCount(samples.count)),
                  let destination = buffer.floatChannelData?[0] else {
                failed = true
                return
            }
            buffer.frameLength = AVAudioFrameCount(samples.count)
            samples.withUnsafeBufferPointer { source in
                if let base = source.baseAddress {
                    destination.update(from: base, count: samples.count)
                }
            }
            do { try file.write(from: buffer) }
            catch { failed = true }
        }
    }

    func finish() {
        queue.async { [self] in
            guard !closed else { return }
            closed = true
            let dropped = overflow.wait(timeout: .now()) == .success
            let valid = !failed && !dropped && (file?.length ?? 0) > 0
            file = nil
            if !valid { try? FileManager.default.removeItem(at: url) }
            onFinished(valid ? url : nil)
        }
    }
}

// One microphone session per exercise; no speech recognizer gates movement.
@MainActor
final class MountainAudioModel {
    private let engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "salis.mountain.breathcycle", qos: .userInitiated)
    private var worker: MountainCaptureWorker?
    private var recorder: MountainComparisonRecorder?
    private var running = false
    private var installed = false
    private var sessionActive = false
    private(set) var microphoneRoute = ""
    private var captureID = UUID()

    var onFrames: (([MountainSignal]) -> Void)?
    var onError: ((String) -> Void)?

    func authorize() async -> Bool {
        guard let s = Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") as? String,
              !s.isEmpty else { return false }
        if #available(iOS 17.0, *) {
            return await AVAudioApplication.requestRecordPermission()
        }
        return await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission {
                continuation.resume(returning: $0)
            }
        }
    }

    func start(startupRobust: Bool = false, gentleAir: Bool = false,
               recordingURL: URL? = nil,
               recordingFinished: @escaping @Sendable (URL?) -> Void = { _ in }) async throws {
        guard !running else { return }
        let session = AVAudioSession.sharedInstance()
        let id = UUID()
        captureID = id
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            // Haptics must still work while the mic records (iOS turns them off by default)
            try? session.setAllowHapticsAndSystemSoundsDuringRecording(true)
            try session.setActive(true)
            sessionActive = true
            // V6 device log: route=["MicrophoneWired"]. Prefer built-in
            // when available and verify the route before installing the tap.
            let available = session.availableInputs ?? []
            print("[SALIS-ROUTE] available=\(available.map { $0.portType.rawValue + " " + $0.portName })")
            if let internalMic = available.first(where: { $0.portType == .builtInMic }) {
                do {
                    try session.setPreferredInput(internalMic)
                    for _ in 0..<8 {
                        guard !Task.isCancelled, captureID == id else { throw CancellationError() }
                        if session.currentRoute.inputs.contains(where: { $0.portType == .builtInMic }) { break }
                        try await Task.sleep(nanoseconds: 50_000_000)
                    }
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    print("[SALIS-ROUTE] preferred input failed: \(error.localizedDescription)")
                }
            }
            guard !Task.isCancelled, captureID == id else { throw CancellationError() }
            microphoneRoute = session.currentRoute.inputs.map { $0.portType.rawValue }.joined(separator: ",")
            print("[SALIS-ROUTE] selected=\(microphoneRoute)")
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate >= 8000, format.channelCount > 0 else {
                throw NSError(domain: "SalisMountain", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "المدخل الصوتي غير متاح"])
            }
            let recorder = recordingURL.flatMap {
                MountainComparisonRecorder(url: $0, sampleRate: format.sampleRate,
                                           onFinished: recordingFinished)
            }
            self.recorder = recorder
            if recorder == nil { recordingFinished(nil) }
            let worker = MountainCaptureWorker()
            worker.gate.setRobustStartup(startupRobust)
            worker.gate.setGentleAirMode(gentleAir)
            self.worker = worker
            let queue = self.queue
            let slots = DispatchSemaphore(value: 6)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) {
                @Sendable [weak self] buffer, _ in
                guard let samples = buffer.floatChannelData?[0],
                      buffer.frameLength > 0 else { return }
                let canProcess = slots.wait(timeout: .now()) == .success
                guard canProcess || recorder != nil else { return }
                let copy = Array(UnsafeBufferPointer(start: samples, count: Int(buffer.frameLength)))
                recorder?.append(copy)
                guard canProcess else { return }
                let rate = buffer.format.sampleRate
                queue.async { [weak self] in
                    let frames = worker.gate.process(copy, sampleRate: rate)
                    slots.signal()
                    guard !frames.isEmpty else { return }
                    DispatchQueue.main.async {
                        guard let self, self.running, self.captureID == id else { return }
                        self.onFrames?(frames)
                    }
                }
            }
            installed = true
            engine.prepare()
            try engine.start()
            running = true
            print("[SALIS-E] MIC START rate=\(format.sampleRate) route=\(session.currentRoute.inputs.map { $0.portType.rawValue })")
        } catch {
            if captureID == id { stop() }
            throw error
        }
    }

    func sensitivity(_ amount: Double) {
        guard let worker else { return }
        queue.async { worker.gate.sensitivity(amount) }
    }

    func stop() {
        let wasActive = running || installed || sessionActive
        captureID = UUID()
        running = false
        sessionActive = false
        microphoneRoute = ""
        worker = nil
        engine.stop()
        if installed {
            engine.inputNode.removeTap(onBus: 0)
            installed = false
        }
        recorder?.finish()
        recorder = nil
        engine.reset()
        if wasActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}


// Reference samples are edited repetitions of the original spoken word.
enum MountainComparisonCatalog {
    private static let samples: [String: String] = [
        "أمل": "bird_model_01",
        "أماني": "bird_model_02",
        "إيمان": "bird_model_03",
        "أسامة": "bird_model_04",
        "أولوية": "bird_model_05",
        "إنجاز": "bird_model_06",
        "اجتماع": "bird_model_07",
        "إنسان": "bird_model_08",
        "هالة": "bird_model_09",
        "هوية": "bird_model_10",
        "هدف": "bird_model_11",
        "سلام": "bird_model_12",
        "سوق": "bird_model_13",
        "شاي": "bird_model_14",
        "شعور": "bird_model_15",
        "شغف": "bird_model_16",
        "فرصة": "bird_model_17",
        "فكر": "bird_model_18",
        "فيل": "bird_model_19",
        "ماء": "bird_model_20",
        "موعد": "bird_model_21",
        "مناقشة": "bird_model_22",
        "مشاركة": "bird_model_23",
        "مسؤولية": "bird_model_24",
        "مستقبل": "bird_model_25",
        "مشروع": "bird_model_26",
        "مهارة": "bird_model_27",
        "نور": "bird_model_28",
        "نجاح": "bird_model_29",
        "نتيجة": "bird_model_30",
        "لياقة": "bird_model_31",
        "لغة": "bird_model_32",
        "يوم": "bird_model_33",
        "مقابلة": "bird_model_34",
        "تقديم": "bird_model_35",
        "تطوير": "bird_model_36",
        "تجربة": "bird_model_37",
        "تدريب": "bird_model_38",
        "قرار": "bird_model_39",
        "قيادة": "bird_model_40",
        "قمر": "bird_model_41",
        "كتاب": "bird_model_42",
        "تواصل": "bird_model_43",
        "دافع": "bird_model_44",
        "بيت": "bird_model_45",
        "استقلال": "bird_model_46",
        "استراتيجية": "bird_model_47",
        "استمرارية": "bird_model_48",
        "مستشفى": "bird_model_49",
        "اجتماعات": "bird_model_50",
        "اختصاصي": "bird_model_51",
        "استكشاف": "bird_model_52",
        "انتخابات": "bird_model_53",
        "استخدامات": "bird_model_54",
    ]

    static func resource(for word: String) -> String? {
        samples[word.precomposedStringWithCanonicalMapping]
    }

    static func url(for word: String) -> URL? {
        guard let name = resource(for: word) else { return nil }
        return Bundle.main.url(forResource: name, withExtension: "m4a")
            ?? Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "Resources")
    }
}
