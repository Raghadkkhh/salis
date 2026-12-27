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

// One microphone session per exercise; no speech recognizer gates movement.
@MainActor
final class MountainAudioModel {
    private let engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "salis.mountain.breathcycle", qos: .userInitiated)
    private var worker: MountainCaptureWorker?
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

    func start(startupRobust: Bool = false, gentleAir: Bool = false) async throws {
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
            let worker = MountainCaptureWorker()
            worker.gate.setRobustStartup(startupRobust)
            worker.gate.setGentleAirMode(gentleAir)
            self.worker = worker
            let queue = self.queue
            let slots = DispatchSemaphore(value: 6)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) {
                @Sendable [weak self] buffer, _ in
                guard let samples = buffer.floatChannelData?[0],
                      buffer.frameLength > 0,
                      slots.wait(timeout: .now()) == .success else { return }
                let copy = Array(UnsafeBufferPointer(start: samples, count: Int(buffer.frameLength)))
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
        engine.reset()
        if wasActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
