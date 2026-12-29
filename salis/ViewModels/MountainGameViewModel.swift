//
//  MountainGameViewModel.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//

import Foundation
import Combine

@MainActor
final class MountainGameViewModel: ObservableObject {
    @Published private(set) var exercise = MountainExercise()
    @Published private(set) var running = false
    @Published private(set) var starting = false
    @Published private(set) var ready = false
    @Published private(set) var signal = MountainSignal()
    @Published private(set) var error: String?
    @Published private(set) var microphoneRoute = ""
    @Published private(set) var diagnosticLabel: String?
    @Published var sensitivity = 0.0 {
        didSet { audio.sensitivity(sensitivity) }
    }

    @Published var shortAirTrial = false
    @Published var adaptiveAirTrial = true {
        didSet { if adaptiveAirTrial { robustStartup = true; shortAirTrial = false } }
    }
    @Published var robustStartup = true {
        didSet { if robustStartup { shortAirTrial = false } }
    }
    @Published var longerPauses = false {
        didSet {
            var next = exercise
            next.setPauseAllowance(longerPauses ? 1.8 : 1.05)
            exercise = next
        }
    }

    private let audio = MountainAudioModel()
    private var recordingCandidate: URL?
    @Published private(set) var comparisonRecordingURL: URL?
    @Published private(set) var comparisonRecordingPending = false

    func clearComparisonRecording() {
        // A still-closing file is deleted by its completion callback.
        if let url = comparisonRecordingURL { try? FileManager.default.removeItem(at: url) }
        recordingCandidate = nil
        comparisonRecordingURL = nil
        comparisonRecordingPending = false
    }

    private func acceptRecording(_ url: URL?, candidate: URL) {
        guard recordingCandidate == candidate else {
            if let url { try? FileManager.default.removeItem(at: url) }
            return
        }
        comparisonRecordingPending = false
        comparisonRecordingURL = url
        if url == nil { try? FileManager.default.removeItem(at: candidate) }
    }
    private var clock: AnyCancellable?
    private var startTask: Task<Void, Never>?
    private var sessionID = UUID()
    private var lastTick = Date()
    private var lastLog = 0
    private var startedAt = Date.distantPast

    init() {
        audio.onFrames = { [weak self] frames in self?.receive(frames) }
        clock = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common)
            .autoconnect().sink { [weak self] date in self?.tick(date) }
    }

    var instruction: String {
        if starting { return "لحظة، نجهز الميكروفون" }
        if exercise.phase == .finished { return "أحسنت، خلصت التمرين" }
        if !running { return "نفس مريح، ثم قل الكلمة" }
        if !ready { return "استرخِ لحظة…" }
        switch exercise.phase {
        case .waiting: return exercise.strategyNote.isEmpty ? "نفس مريح + الكلمة" : "خذ وقتك، وابدأ من جديد"
        case .air: return "وصلت إشارة هوائية، قل الكلمة على راحتك"
        case .verifying: return "أكمل الكلمة بهدوء"
        case .retry: return "خذ وقتك، كمّل متى ما كنت جاهز"
        case .speaking: return "أكمل الكلمة على راحتك"
        case .crest: return "استعد للشهيق"
        case .descending: return "شهيق مريح"
        case .finished: return "أحسنت، خلصت التمرين"
        }
    }

    // Only a local word-bank cursor, not a sensing or scoring setting.
    private var practiceWordIndex = max(0, UserDefaults.standard.integer(forKey: "SalisV1PracticeWordIndex54")) % MountainWordBank.words.count

    func advancePracticeWord() {
        practiceWordIndex = MountainWordBank.next(after: practiceWordIndex)
        UserDefaults.standard.set(practiceWordIndex, forKey: "SalisV1PracticeWordIndex54")
    }

    func start(resumingFrom completed: Int = 0) {
        guard !running, !starting else { return }
        stop()
        if completed > 0 {
            var next = exercise
            next.resume(completed: completed)
            exercise = next
        }
        clearComparisonRecording()
        let id = UUID()
        sessionID = id
        starting = true
        startTask = Task { [weak self] in
            guard let self else { return }
            let permitted = await audio.authorize()
            guard !Task.isCancelled, sessionID == id else { return }
            guard permitted else {
                starting = false
                error = "اسمح باستخدام الميكروفون من الإعدادات."
                return
            }
            do {
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("salis_bird_\(id.uuidString).caf")
                recordingCandidate = url
                comparisonRecordingPending = true
                try await audio.start(startupRobust: robustStartup, gentleAir: adaptiveAirTrial,
                                      recordingURL: url) { [weak self] finalized in
                    Task { @MainActor in
                        guard let self else {
                            if let finalized { try? FileManager.default.removeItem(at: finalized) }
                            return
                        }
                        self.acceptRecording(finalized, candidate: url)
                    }
                }
                guard !Task.isCancelled, sessionID == id else { return }
                audio.sensitivity(sensitivity)
                microphoneRoute = audio.microphoneRoute
                starting = false
                running = true
                startedAt = Date()
                print("[SALIS-E3] continuity patch active")
                print("[SALIS-AB] profile=\(adaptiveAirTrial ? "E" : (robustStartup ? "C" : (shortAirTrial ? "B" : "A")))")
            } catch {
                guard sessionID == id else { return }
                comparisonRecordingPending = false
                self.error = error.localizedDescription
                starting = false
            }
        }
    }

    private var muteUntil = Date.distantPast

    func muteMic(for seconds: Double) {
        muteUntil = Date().addingTimeInterval(seconds)
    }

    private func receive(_ frames: [MountainSignal]) {
        guard running, Date() >= muteUntil, let last = frames.last else { return }
        if let label = diagnosticLabel {
            for f in frames {
                print("[SALIS-CAL] label=\(label) frame=\(f.frameCount) rms=\(f.rmsDB) high=\(f.airDB) floor=\(f.noiseDB) highFloor=\(f.airNoiseDB) periodic=\(f.periodicity) air=\(f.air) softAir=\(f.airEvidence) earlyAir=\(f.earlyAirEvidence) voice=\(f.voice) calibrated=\(f.calibrated)")
            }
        }
        var next = exercise
        if diagnosticLabel == nil {
            for f in frames { next.receive(f) }
        }
        if next != exercise {
            if next.phase != exercise.phase {
                print("[SALIS-E] PHASE \(exercise.phase.rawValue) -> \(next.phase.rawValue) reason=\(next.strategyNote) evidence=\(next.onsetDebug)")
            }
            exercise = next
        }
        let display = frames.max(by: { $0.rmsDB < $1.rmsDB }) ?? last
        signal = display
        if last.calibrated && !ready { ready = true }
        if last.frameCount - lastLog >= 25 || lastLog == 0 {
            lastLog = last.frameCount
            print("[SALIS-E] frame=\(last.frameCount) db=\(last.rmsDB) floor=\(last.noiseDB) high=\(last.airDB) highFloor=\(last.airNoiseDB) periodic=\(last.periodicity) air=\(last.air) softAir=\(last.airEvidence) earlyAir=\(last.earlyAirEvidence) voice=\(last.voice) phase=\(exercise.phase.rawValue) position=\(exercise.position)")
        }
        if error != nil { error = nil }
    }

    private func tick(_ date: Date) {
        let dt = min(max(date.timeIntervalSince(lastTick), 0), 0.05)
        lastTick = date
        guard running, diagnosticLabel == nil else { return }
        var next = exercise
        next.tick(dt)
        if next != exercise {
            if next.phase != exercise.phase {
                print("[SALIS-E] PHASE \(exercise.phase.rawValue) -> \(next.phase.rawValue) reason=\(next.strategyNote) evidence=\(next.onsetDebug)")
            }
            exercise = next
        }
        if exercise.phase == .finished {
            audio.stop()
            running = false
        } else if signal.frameCount == 0 && date.timeIntervalSince(startedAt) > 3 && error == nil {
            error = "الميكروفون لم يرسل عينات صوتية. أوقفي التمرين وأعيدي تشغيله."
        }
    }

    // This is a developer-only tool. No audio recordings or user-facing
    // calibration screens. Each tag is the instructed action, not ground truth.
    func markDiagnostic(_ label: String?) {
        guard running, ready else { return }
        if let old = diagnosticLabel { print("[SALIS-CAL] END label=\(old) frame=\(signal.frameCount)") }
        diagnosticLabel = label
        if let label {
            print("[SALIS-CAL] BEGIN label=\(label) frame=\(signal.frameCount) route=\(microphoneRoute)")
        }
        // Restart the practice path after diagnostic mode rather than mixing
        // labelled test samples with exercise completions.
        var fresh = MountainExercise()
        fresh.setPracticeWord(MountainWordBank.word(at: practiceWordIndex))
        fresh.setPauseAllowance(longerPauses ? 1.8 : 1.05)
        fresh.setShortAirTrial(shortAirTrial && !robustStartup && !adaptiveAirTrial)
        fresh.setAdaptiveAirTrial(adaptiveAirTrial)
        fresh.setNaturalOnsetTrial(adaptiveAirTrial)
        exercise = fresh
    }

    func stop() {
        if let label = diagnosticLabel { print("[SALIS-CAL] END label=\(label) frame=\(signal.frameCount)") }
        diagnosticLabel = nil
        microphoneRoute = ""
        startTask?.cancel()
        sessionID = UUID()
        audio.stop()
        running = false; starting = false; ready = false
        var fresh = MountainExercise()
        fresh.setPracticeWord(MountainWordBank.word(at: practiceWordIndex))
        fresh.setPauseAllowance(longerPauses ? 1.8 : 1.05)
        fresh.setShortAirTrial(shortAirTrial && !robustStartup && !adaptiveAirTrial)
        fresh.setAdaptiveAirTrial(adaptiveAirTrial)
        fresh.setNaturalOnsetTrial(adaptiveAirTrial)
        exercise = fresh
        signal = MountainSignal()
        error = nil; lastLog = 0
    }
}

