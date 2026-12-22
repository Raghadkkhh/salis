//
//  BirdGameView.swift
//  salis
//
//  Created by Raghad Alsnaie on 22/12/2026.
//

import SwiftUI
import SpriteKit
import Combine

struct BirdGameView: View {

// MARK: - Game Dependencies

@StateObject private var audioEngine = VoiceAudioEngine()

@State private var scene = BirdGameScene(
size: CGSize(width: 390, height: 500)
)

// MARK: - User Interface

var body: some View {

VStack(spacing: 20) {

Text("سَلِس")
.font(.largeTitle.bold())

Text("تجربة التحكم الصوتي")
.font(.headline)
.foregroundStyle(.secondary)

// Game Area

SpriteView(scene: scene)
.frame(height: 420)
.clipShape(
RoundedRectangle(cornerRadius: 24)
)
.accessibilityLabel("منطقة لعبة العصفور")

// Audio Level

VStack(alignment: .leading, spacing: 8) {

Text("مستوى الصوت")
.font(.subheadline)

ProgressView(
value: Double(audioEngine.audioLevel)
)
.tint(.green)

Text(
"\(Int(audioEngine.decibels)) dBFS"
)
.font(.caption.monospacedDigit())
.foregroundStyle(.secondary)
}

// Audio Status

HStack(spacing: 8) {

Circle()
.fill(
audioEngine.isVoiceDetected
? Color.green
: Color.gray
)
.frame(width: 10, height: 10)

Text(
audioEngine.isVoiceDetected
? "تم التقاط صوت"
: "لا توجد إشارة صوتية كافية"
)
.font(.subheadline)
}

// Start and Stop Button

Button {

if audioEngine.isRunning {

audioEngine.stop()
scene.resetBird()

} else {

scene.resetBird()

Task {
await audioEngine.start()
}
}

} label: {

Label(
audioEngine.isRunning
? "إيقاف التجربة"
: "ابدأ التجربة",

systemImage: audioEngine.isRunning
? "stop.fill"
: "mic.fill"
)
.font(.headline)
.frame(maxWidth: .infinity)
.padding()
.foregroundStyle(.white)
.background(.black)
.clipShape(
RoundedRectangle(cornerRadius: 16)
)
}

// Error Handling

if let error = audioEngine.errorMessage {

Text(error)
.font(.caption)
.foregroundStyle(.red)
}
}
.padding(24)

// Connect Audio to Bird Movement

.onReceive(audioEngine.$audioLevel) { level in
scene.audioLevel = level
}

// Release Microphone

.onDisappear {
audioEngine.stop()
scene.resetBird()
}
}
}
