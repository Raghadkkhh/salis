//
//  VoiceAudioEngine .swift
//  salis
//
//  Created by Raghad Alsnaie on 22/12/2026.
//

import Foundation
import AVFoundation
import Accelerate
import Combine

final class VoiceAudioEngine: ObservableObject {

// MARK: - Published Properties

@Published private(set) var audioLevel: Float = 0
@Published private(set) var decibels: Float = -80
@Published private(set) var isVoiceDetected = false
@Published private(set) var isRunning = false
@Published private(set) var errorMessage: String?

// MARK: - Audio Engine

private let engine = AVAudioEngine()
private var tapInstalled = false
private var sessionID = UUID()

// MARK: - Audio Configuration

private let noiseThreshold: Float = -45
private let comfortableLevel: Float = -20
private let smoothingFactor: Float = 0.25

// MARK: - Microphone Permission

func requestPermission() async -> Bool {
if #available(iOS 17.0, *) {
return await AVAudioApplication.requestRecordPermission()
} else {
return await withCheckedContinuation { continuation in
AVAudioSession.sharedInstance()
.requestRecordPermission { granted in
continuation.resume(returning: granted)
}
}
}
}

// MARK: - Start Listening

@MainActor
func start() async {

guard !isRunning else { return }

errorMessage = nil

guard await requestPermission() else {
errorMessage = "لم يتم السماح باستخدام الميكروفون"
return
}

guard !isRunning else { return }

do {
let session = AVAudioSession.sharedInstance()

try session.setCategory(
.playAndRecord,
mode: .measurement,
options: [.defaultToSpeaker]
)

try session.setActive(true)

let input = engine.inputNode
let format = input.outputFormat(forBus: 0)

guard format.sampleRate > 0,
format.channelCount > 0 else {
throw NSError(
domain: "VoiceAudioEngine",
code: 1,
userInfo: [
NSLocalizedDescriptionKey:
"Microphone input is unavailable."
]
)
}

let currentSession = UUID()
sessionID = currentSession

input.installTap(
onBus: 0,
bufferSize: 1024,
format: format
) { [weak self] buffer, _ in

guard let samples = buffer.floatChannelData?[0],
buffer.frameLength > 0 else {
return
}

var rms: Float = 0

vDSP_rmsqv(
samples,
1,
&rms,
vDSP_Length(buffer.frameLength)
)

let db = max(
-80,
20 * log10(max(rms, 0.000001))
)

DispatchQueue.main.async { [weak self] in
guard let self,
self.isRunning,
self.sessionID == currentSession else {
return
}

self.processAudio(decibels: db)
}
}

tapInstalled = true

engine.prepare()
try engine.start()

isRunning = true

} catch {
stop()
errorMessage = error.localizedDescription
}
}

// MARK: - Audio Analysis

@MainActor
private func processAudio(decibels db: Float) {

decibels = db

let normalized = min(
max(
(db - noiseThreshold) /
(comfortableLevel - noiseThreshold),
0
),
1
)

audioLevel += smoothingFactor *
(normalized - audioLevel)

isVoiceDetected = db > noiseThreshold
}

// MARK: - Stop Listening

@MainActor
func stop() {

sessionID = UUID()
isRunning = false

engine.stop()

if tapInstalled {
engine.inputNode.removeTap(onBus: 0)
tapInstalled = false
}

engine.reset()

audioLevel = 0
decibels = -80
isVoiceDetected = false

try? AVAudioSession.sharedInstance().setActive(
false,
options: .notifyOthersOnDeactivation
)
}
}
