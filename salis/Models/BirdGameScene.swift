//
//  BirdGameScene.swift
//  salis
//
//  Created by Raghad Alsnaie on 22/12/2026.
//

import SpriteKit

final class BirdGameScene: SKScene {

// MARK: - Game Objects

private let bird = SKShapeNode(
ellipseOf: CGSize(width: 46, height: 34)
)

// MARK: - Voice Input

var audioLevel: Float = 0

// MARK: - Movement Configuration

private var verticalVelocity: CGFloat = 0
private var lastUpdateTime: TimeInterval = 0

private let gravity: CGFloat = 350
private let liftForce: CGFloat = 750

private let maxRiseSpeed: CGFloat = 180
private let maxFallSpeed: CGFloat = 130

// MARK: - Scene Setup

override func didMove(to view: SKView) {

backgroundColor = SKColor(
red: 0.92,
green: 0.96,
blue: 0.99,
alpha: 1
)

scaleMode = .resizeFill

setupBird()
}

// MARK: - Bird Setup

private func setupBird() {

guard bird.parent == nil else { return }

bird.fillColor = .orange
bird.strokeColor = .clear

bird.position = CGPoint(
x: size.width * 0.70,
y: size.height * 0.50
)

bird.zPosition = 10

addChild(bird)

// Temporary eye

let eye = SKShapeNode(circleOfRadius: 3)

eye.fillColor = .black
eye.strokeColor = .clear

eye.position = CGPoint(x: -12, y: 5)

bird.addChild(eye)
}

// MARK: - Game Loop

override func update(_ currentTime: TimeInterval) {

guard lastUpdateTime != 0 else {
lastUpdateTime = currentTime
return
}

let deltaTime = CGFloat(
min(currentTime - lastUpdateTime, 0.05)
)

lastUpdateTime = currentTime

updateBirdMovement(deltaTime: deltaTime)
}

// MARK: - Bird Movement

private func updateBirdMovement(deltaTime: CGFloat) {

let voice = CGFloat(
min(max(audioLevel, 0), 1)
)

let lift = voice * liftForce

let acceleration = lift - gravity

verticalVelocity += acceleration * deltaTime

verticalVelocity = min(
max(verticalVelocity, -maxFallSpeed),
maxRiseSpeed
)

bird.position.y += verticalVelocity * deltaTime

// Keep the bird inside the screen

let bottomLimit: CGFloat = 35
let topLimit = max(bottomLimit, size.height - 35)

if bird.position.y <= bottomLimit {
bird.position.y = bottomLimit
verticalVelocity = 0
}

if bird.position.y >= topLimit {
bird.position.y = topLimit
verticalVelocity = 0
}

// Keep horizontal position fixed

bird.position.x = size.width * 0.70
}

// MARK: - Reset

func resetBird() {

verticalVelocity = 0
audioLevel = 0
lastUpdateTime = 0

bird.position = CGPoint(
x: size.width * 0.70,
y: size.height * 0.50
)
}
}
