//
//  Untitled.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//
import Foundation

// MARK: - Audio Features

struct AudioFeatures {

    let rms: Float
    let decibels: Float
    let peakAmplitude: Float
    let zeroCrossingRate: Float
    let duration: Double
    let sampleRate: Double
    let sampleCount: Int
}

// MARK: - Acoustic Activity

struct AcousticActivity {

    var isCalibrating = true
    var calibrationProgress: Double = 0

    var noiseFloor: Float = -80
    var threshold: Float = -60

    var isSignalActive = false

    var signalDuration: Double = 0
    var pauseDuration: Double = 0
    var lastSignalDuration: Double = 0

    var controlLevel: Float = 0
}

// MARK: - Salis Speech Engine

final class SalisSpeechEngine {

    private let calibrationDuration: Double = 2

    private let noiseMargin: Float = 7
    private let hysteresis: Float = 4

    private let releaseHold: Double = 0.08

    private var calibrationElapsed: Double = 0
    private var releaseElapsed: Double = 0

    private var noiseSamples: [Float] = []

    private(set) var activity = AcousticActivity()

    private let acousticAnalyzer = AcousticSignalAnalyzer()

    private let onsetAnalyzer = AcousticOnsetAnalyzer()

    private let airVoiceAnalyzer =
        AirVoiceTransitionAnalyzer()

    func trackAirVoice(
        samples: [Float],
        features: AudioFeatures
    ) -> AirVoiceAnalysis {

        airVoiceAnalyzer.analyze(
            samples: samples,
            sampleRate: features.sampleRate
        )
    }

    func trackOnset(
        samples: [Float],
        features: AudioFeatures
    ) -> OnsetAnalysis {

        onsetAnalyzer.analyze(
            samples: samples,
            features: features,
            activity: activity
        )
    }

    func trackAcoustics(
        samples: [Float],
        features: AudioFeatures
    ) -> AcousticAnalysis {

        acousticAnalyzer.analyze(
            samples: samples,
            features: features,
            activity: activity
        )
    }

    // MARK: - Feature Extraction

    func analyze(
        samples: [Float],
        sampleRate: Double
    ) -> AudioFeatures? {

        guard samples.count > 1,
              sampleRate.isFinite,
              sampleRate > 0 else {

            return nil
        }

        var sum: Double = 0
        var peak: Float = 0
        var crossings = 0

        for i in samples.indices {

            let sample = samples[i]

            guard sample.isFinite else {
                return nil
            }

            sum += Double(sample) * Double(sample)

            peak = max(peak, abs(sample))

            if i > 0 {

                if (sample >= 0) != (samples[i - 1] >= 0) {

                    crossings += 1
                }
            }
        }

        let rms = Float(
            sqrt(sum / Double(samples.count))
        )

        let db = max(
            -80,
            20 * log10(max(rms, 0.000001))
        )

        return AudioFeatures(
            rms: rms,
            decibels: db,
            peakAmplitude: peak,
            zeroCrossingRate:
                Float(crossings) / Float(samples.count - 1),
            duration: Double(samples.count) / sampleRate,
            sampleRate: sampleRate,
            sampleCount: samples.count
        )
    }

    // MARK: - Adaptive Acoustic Activity

    func trackActivity(
        features: AudioFeatures
    ) -> AcousticActivity {

        guard features.duration.isFinite,
              features.duration > 0,
              features.decibels.isFinite else {

            return activity
        }

        let dt = features.duration

        if activity.isCalibrating {

            noiseSamples.append(features.decibels)

            calibrationElapsed += dt

            activity.calibrationProgress = min(
                calibrationElapsed / calibrationDuration,
                1
            )

            if calibrationElapsed >= calibrationDuration {

                let sorted = noiseSamples.sorted()

                activity.noiseFloor =
                    sorted[sorted.count / 2]

                activity.threshold = min(
                    -8,
                    max(-76, activity.noiseFloor + noiseMargin)
                )

                activity.isCalibrating = false
                activity.calibrationProgress = 1

                noiseSamples.removeAll()
            }

            return activity
        }

        let threshold = activity.isSignalActive
            ? activity.threshold - hysteresis
            : activity.threshold

        let detected = features.decibels > threshold

        if detected {

            if !activity.isSignalActive {

                activity.signalDuration = 0
            }

            activity.isSignalActive = true

            activity.signalDuration += dt + releaseElapsed

            releaseElapsed = 0

            activity.pauseDuration = 0

        } else if activity.isSignalActive {

            releaseElapsed += dt

            if releaseElapsed >= releaseHold {

                activity.lastSignalDuration =
                    activity.signalDuration

                activity.signalDuration = 0

                activity.pauseDuration = releaseElapsed

                releaseElapsed = 0

                activity.isSignalActive = false
            }

        } else {

            activity.pauseDuration += dt
        }

        // Adaptive game control

        if activity.isSignalActive {

            let difference =
                features.decibels - activity.threshold

            let normalized = min(
                max(difference / 12, 0),
                1
            )

            activity.controlLevel =
                0.57 + normalized * 0.22

        } else {

            activity.controlLevel = 0
        }

        return activity
    }

    // MARK: - Reset

    func reset() {

        acousticAnalyzer.reset()
        onsetAnalyzer.reset()
        airVoiceAnalyzer.reset()

        calibrationElapsed = 0
        releaseElapsed = 0

        noiseSamples.removeAll()

        activity = AcousticActivity()
    }
}


// MARK: - Acoustic Signal Classification

enum AcousticSignalKind: String {
    case calibrating
    case quiet
    case voiced
    case airLike
    case unclassified
}

struct AcousticAnalysis {

    var kind: AcousticSignalKind = .calibrating

    var periodicity: Double = 0

    var voicedDuration: Double = 0
    var lastVoicedDuration: Double = 0

    var quietDuration: Double = 0

    var levelVariation: Double?

    var airLikeDuration: Double = 0
}

// MARK: - Acoustic Signal Analyzer

final class AcousticSignalAnalyzer {

    private var result = AcousticAnalysis()

    private var airCandidateDuration: Double = 0

    private var voicedLevels: [
        (duration: Double, db: Double)
    ] = []

    func reset() {
        result = AcousticAnalysis()
        airCandidateDuration = 0
        voicedLevels.removeAll()
    }

    func analyze(
        samples: [Float],
        features: AudioFeatures,
        activity: AcousticActivity
    ) -> AcousticAnalysis {

        if activity.isCalibrating {
            reset()
            return result
        }

        let dt = features.duration

        // Measure current acoustic frame independently
        // from the V3 game-control release hold.

        let active = features.decibels > activity.threshold

        let periodicity = active
            ? measurePeriodicity(
                samples: samples,
                sampleRate: features.sampleRate
            )
            : 0

        result.periodicity = periodicity

        let crossingsPerSecond =
            Double(features.zeroCrossingRate)
            * features.sampleRate

        let crestFactor =
            features.peakAmplitude / max(features.rms, 0.000001)

        let voiced = active && periodicity >= 0.65

        let airCandidate =
            active &&
            periodicity < 0.38 &&
            crossingsPerSecond > 1000 &&
            crestFactor < 8

        if voiced {

            result.kind = .voiced
            result.voicedDuration += dt
            result.quietDuration = 0
            result.airLikeDuration = 0
            airCandidateDuration = 0

            updateLevelVariation(
                db: Double(features.decibels),
                duration: dt
            )

        } else {

            if result.voicedDuration > 0 {
                result.lastVoicedDuration =
                    result.voicedDuration
            }

            result.voicedDuration = 0
            result.levelVariation = nil

            voicedLevels.removeAll()

            if !active {

                result.kind = .quiet
                result.quietDuration += dt
                result.airLikeDuration = 0
                airCandidateDuration = 0

            } else {

                result.quietDuration = 0

                if airCandidate {

                    airCandidateDuration += dt

                    if airCandidateDuration >= 0.15 {

                        result.kind = .airLike

                        result.airLikeDuration =
                            airCandidateDuration

                    } else {

                        result.kind = .unclassified
                        result.airLikeDuration = 0
                    }

                } else {

                    airCandidateDuration = 0
                    result.airLikeDuration = 0
                    result.kind = .unclassified
                }
            }
        }

        return result
    }

    // MARK: - Normalized Autocorrelation

    private func measurePeriodicity(
        samples: [Float],
        sampleRate: Double
    ) -> Double {

        guard samples.count > 1,
              sampleRate.isFinite,
              sampleRate >= 8000 else {
            return 0
        }

        // Reduce processing cost by averaging samples.

        let factor = max(1, Int(sampleRate / 8000))
        let effectiveRate = sampleRate / Double(factor)

        let windowLength = min(
            samples.count,
            Int(sampleRate * 0.045)
        )

        let start = samples.count - windowLength

        var reduced: [Double] = []

        var i = start

        while i + factor <= samples.count {

            var sum: Double = 0

            for j in 0..<factor {
                sum += Double(samples[i + j])
            }

            reduced.append(sum / Double(factor))
            i += factor
        }

        guard reduced.count >= Int(effectiveRate * 0.025) else {
            return 0
        }

        let mean =
            reduced.reduce(0, +) / Double(reduced.count)

        for i in reduced.indices {
            reduced[i] -= mean
        }

        let minLag = max(2, Int(effectiveRate / 400))

        let maxLag = min(
            Int(effectiveRate / 70),
            reduced.count / 2
        )

        guard maxLag >= minLag else {
            return 0
        }

        var best: Double = 0

        for lag in minLag...maxLag {

            var cross: Double = 0
            var energyA: Double = 0
            var energyB: Double = 0

            for i in 0..<(reduced.count - lag) {

                let a = reduced[i]
                let b = reduced[i + lag]

                cross += a * b
                energyA += a * a
                energyB += b * b
            }

            let denominator = sqrt(energyA * energyB)

            if denominator > 0.000000000001 {

                let correlation = cross / denominator

                best = max(best, correlation)
            }
        }

        return min(max(best, 0), 1)
    }

    // MARK: - Voice Level Variation

    private func updateLevelVariation(
        db: Double,
        duration: Double
    ) {

        voicedLevels.append((duration, db))

        while voicedLevels.count > 1 &&
              voicedLevels.reduce(0, { $0 + $1.duration }) > 0.6 {

            voicedLevels.removeFirst()
        }

        let totalDuration =
            voicedLevels.reduce(0.0) { $0 + $1.duration }

        guard voicedLevels.count >= 3,
              totalDuration >= 0.15 else {

            result.levelVariation = nil
            return
        }

        let mean = voicedLevels.reduce(0.0) {
            $0 + $1.db * $1.duration
        } / totalDuration

        let variance = voicedLevels.reduce(0.0) {

            let difference = $1.db - mean

            return $0 +
                difference * difference * $1.duration

        } / totalDuration

        result.levelVariation = sqrt(max(variance, 0))
    }
}


// MARK: - Acoustic Onset Analysis

enum OnsetPhase {
    case waiting
    case ready
    case measuring
    case measured
}

struct OnsetAnalysis {

    var phase: OnsetPhase = .waiting

    var riseMilliseconds: Double?

    var measurementCount: Int = 0
}

// MARK: - Acoustic Onset Analyzer

final class AcousticOnsetAnalyzer {

    private(set) var result = OnsetAnalysis()

    private var sampleRate: Double = 0

    private var sampleEnergy: Double = 0
    private var sampleCount: Int = 0

    private var quietDuration: Double = 0

    private var armed = false
    private var measuring = false

    private var envelope: [Double] = []

    private let minimumQuietDuration = 0.15
    private let measurementDuration = 0.22

    func reset() {

        result = OnsetAnalysis()

        sampleRate = 0

        sampleEnergy = 0
        sampleCount = 0

        quietDuration = 0

        armed = false
        measuring = false

        envelope.removeAll()
    }

    func analyze(
        samples: [Float],
        features: AudioFeatures,
        activity: AcousticActivity
    ) -> OnsetAnalysis {

        guard !activity.isCalibrating else {

            reset()
            return result
        }

        let rate = features.sampleRate

        guard rate.isFinite, rate >= 8000 else {
            return result
        }

        if sampleRate != rate {

            reset()
            sampleRate = rate
        }

        let windowSize = max(
            1,
            Int((rate * 0.01).rounded())
        )

        let windowDuration =
            Double(windowSize) / rate

        let threshold = pow(
            10.0,
            Double(activity.threshold) / 20.0
        )

        // Preserve partial windows across audio buffers.

        for sample in samples {

            let value = Double(sample)

            sampleEnergy += value * value

            sampleCount += 1

            if sampleCount >= windowSize {

                let rms = sqrt(
                    sampleEnergy / Double(sampleCount)
                )

                processWindow(
                    rms: rms,
                    duration: windowDuration,
                    threshold: threshold
                )

                sampleEnergy = 0
                sampleCount = 0
            }
        }

        return result
    }

    private func processWindow(
        rms: Double,
        duration: Double,
        threshold: Double
    ) {

        let active = rms > threshold

        if measuring {

            guard active else {

                measuring = false
                armed = false

                envelope.removeAll()

                quietDuration = duration

                result.phase = .waiting

                return
            }

            envelope.append(rms)

            if Double(envelope.count) * duration
                >= measurementDuration {

                completeMeasurement(
                    windowDuration: duration
                )
            }

            return
        }

        if !active {

            quietDuration += duration

            if quietDuration >= minimumQuietDuration {

                armed = true
                result.phase = .ready
            }

            return
        }

        quietDuration = 0

        guard armed else {
            return
        }

        armed = false
        measuring = true

        envelope = [rms]

        result.phase = .measuring
    }

    private func completeMeasurement(
        windowDuration: Double
    ) {

        defer {

            measuring = false

            envelope.removeAll()
        }

        guard let peak = envelope.max(),
              peak > 0 else {

            result.phase = .waiting

            return
        }

        let lowLevel = peak * 0.10

        let highLevel = peak * 0.90

        guard let lowIndex =
            envelope.firstIndex(where: { $0 >= lowLevel }),

            let highIndex =
                envelope.firstIndex(where: { $0 >= highLevel }),

            highIndex >= lowIndex else {

            result.phase = .waiting

            return
        }

        result.riseMilliseconds =
            Double(highIndex - lowIndex)
            * windowDuration * 1000

        result.measurementCount += 1

        result.phase = .measured
    }
}


// MARK: - Air-to-Voice Analysis

enum AirVoicePhase: String {
    case calibrating
    case waiting
    case ready
    case airCandidate
    case voiced
    case transitionObserved
}

struct AirVoiceAnalysis {

    var phase: AirVoicePhase = .calibrating

    var noiseFloor: Double = -80
    var threshold: Double = -76

    var periodicity: Double = 0
    var spectralFlatness: Double = 0

    var airDuration: Double = 0

    var lastTransitionAirDuration: Double?

    var transitionCount: Int = 0

    var voicedStartsWithoutAir: Int = 0

    var controlLevel: Float = 0
}

// MARK: - Streaming Air-to-Voice Analyzer

final class AirVoiceTransitionAnalyzer {

    private var result = AirVoiceAnalysis()

    private var inputRate: Double = 0
    private var effectiveRate: Double = 8000

    private var downsampleFactor = 1

    private var pendingSum: Double = 0
    private var pendingCount = 0

    private var window: [Double] = []

    private var calibrationLevels: [Double] = []

    private var calibrationElapsed: Double = 0

    private var quietDuration: Double = 0

    private var airRun: Double = 0
    private var voiceRun: Double = 0

    private var airEvidence: Double = 0
    private var timeSinceAir: Double = 0

    private var armed = false

    func reset() {

        result = AirVoiceAnalysis()

        inputRate = 0
        effectiveRate = 8000

        downsampleFactor = 1

        pendingSum = 0
        pendingCount = 0

        window.removeAll()
        calibrationLevels.removeAll()

        calibrationElapsed = 0

        quietDuration = 0

        airRun = 0
        voiceRun = 0

        airEvidence = 0
        timeSinceAir = 0

        armed = false
    }

    func analyze(
        samples: [Float],
        sampleRate: Double
    ) -> AirVoiceAnalysis {

        guard sampleRate.isFinite,
              sampleRate >= 8000 else {

            return result
        }

        if inputRate != sampleRate {

            reset()

            inputRate = sampleRate

            downsampleFactor = max(
                1,
                Int(sampleRate / 8000)
            )

            effectiveRate =
                sampleRate / Double(downsampleFactor)
        }

        let windowSize = max(
            1,
            Int((effectiveRate * 0.04).rounded())
        )

        let hopSize = max(
            1,
            Int((effectiveRate * 0.01).rounded())
        )

        let duration =
            Double(hopSize) / effectiveRate

        for sample in samples {

            pendingSum += Double(sample)

            pendingCount += 1

            if pendingCount == downsampleFactor {

                window.append(
                    pendingSum /
                    Double(downsampleFactor)
                )

                pendingSum = 0
                pendingCount = 0

                if window.count >= windowSize {

                    processWindow(
                        window,
                        duration: duration
                    )

                    window.removeFirst(hopSize)
                }
            }
        }

        return result
    }

    private func processWindow(
        _ samples: [Double],
        duration: Double
    ) {

        let mean =
            samples.reduce(0, +) /
            Double(samples.count)

        let centered = samples.map { $0 - mean }

        let energy = centered.reduce(0.0) {
            $0 + $1 * $1
        }

        let rms = sqrt(
            energy / Double(centered.count)
        )

        let db = max(
            -100,
            20 * log10(max(rms, 0.00001))
        )

        result.controlLevel = 0

        // Independent calibration of the air detector.

        if calibrationElapsed < 2 {

            calibrationLevels.append(db)

            calibrationElapsed += duration

            result.phase = .calibrating

            if calibrationElapsed >= 2 {

                let sorted =
                    calibrationLevels.sorted()

                result.noiseFloor =
                    sorted[sorted.count / 2]

                result.threshold = min(
                    -8,
                    max(-88, result.noiseFloor + 4)
                )

                result.phase = .waiting

                calibrationLevels.removeAll()
            }

            return
        }

        let active = db > result.threshold

        let periodicity = active
            ? measurePeriodicity(centered)
            : 0

        result.periodicity = periodicity

        let voiced =
            active && periodicity >= 0.65

        var crossings = 0

        if active {

            for index in 1..<centered.count {

                if (centered[index] >= 0) !=
                    (centered[index - 1] >= 0) {

                    crossings += 1
                }
            }
        }

        let crossingsPerSecond =
            Double(crossings) *
            effectiveRate /
            Double(centered.count - 1)

        let flatness =
            active && !voiced
                ? measureSpectralFlatness(centered)
                : 0

        result.spectralFlatness = flatness

        let airLike =
            active &&
            periodicity < 0.40 &&
            (
                crossingsPerSecond > 500 ||
                flatness > 0.25
            )

        // Establish a new attempt after quiet.

        if !active {

            quietDuration += duration

            voiceRun = 0

            airRun = 0

            result.airDuration = 0

            if airEvidence > 0 {

                timeSinceAir += duration

                if timeSinceAir > 0.16 {

                    airEvidence = 0
                }
            }

            if quietDuration >= 0.14 {

                armed = true

                result.phase = .ready

            } else {

                result.phase = .waiting
            }

            return
        }

        quietDuration = 0

        // A possible unvoiced air segment.

        if airLike {

            voiceRun = 0

            if armed {

                airRun += duration

                if airRun >= 0.05 {

                    airEvidence = max(
                        airEvidence,
                        airRun
                    )

                    timeSinceAir = 0

                    result.airDuration = airRun

                    result.phase = .airCandidate

                    // A restrained lift signal.
                    result.controlLevel = 0.57

                    return
                }
            }

            result.phase = .waiting

            return
        }

        airRun = 0

        result.airDuration = 0

        if airEvidence > 0 {

            timeSinceAir += duration
        }

        // Confirm sustained periodic energy.

        if voiced {

            voiceRun += duration

            result.phase = .voiced

            if armed && voiceRun >= 0.04 {

                if airEvidence >= 0.05 &&
                    timeSinceAir <= 0.16 {

                    result.transitionCount += 1

                    result.lastTransitionAirDuration =
                        airEvidence

                    result.phase =
                        .transitionObserved

                } else {

                    result.voicedStartsWithoutAir += 1
                }

                armed = false

                airEvidence = 0
                timeSinceAir = 0
            }

            return
        }

        voiceRun = 0

        if timeSinceAir > 0.16 {

            airEvidence = 0
        }

        result.phase = .waiting
    }

    // MARK: - Normalized Autocorrelation

    private func measurePeriodicity(
        _ samples: [Double]
    ) -> Double {

        let minLag = max(
            2,
            Int(effectiveRate / 400)
        )

        let maxLag = min(
            samples.count / 2,
            Int(effectiveRate / 70)
        )

        guard maxLag >= minLag else {
            return 0
        }

        var best: Double = 0

        for lag in minLag...maxLag {

            var cross: Double = 0
            var energyA: Double = 0
            var energyB: Double = 0

            for index in 0..<(samples.count - lag) {

                let a = samples[index]
                let b = samples[index + lag]

                cross += a * b

                energyA += a * a
                energyB += b * b
            }

            let denominator =
                sqrt(energyA * energyB)

            if denominator > 0.00000000000001 {

                best = max(
                    best,
                    cross / denominator
                )
            }
        }

        return min(max(best, 0), 1)
    }

    // MARK: - Approximate Spectral Flatness

    private func measureSpectralFlatness(
        _ samples: [Double]
    ) -> Double {

        var logSum: Double = 0

        var powerSum: Double = 0

        var count: Double = 0

        let maximum = min(
            3400,
            Int(effectiveRate / 2) - 200
        )

        guard maximum >= 200 else {
            return 0
        }

        for frequency in stride(
            from: 200,
            through: maximum,
            by: 200
        ) {

            let omega =
                2 * Double.pi *
                Double(frequency) / effectiveRate

            let coefficient = 2 * cos(omega)

            var s1: Double = 0
            var s2: Double = 0

            for sample in samples {

                let s0 =
                    sample + coefficient * s1 - s2

                s2 = s1
                s1 = s0
            }

            let power = max(
                s1 * s1 + s2 * s2
                - coefficient * s1 * s2,
                0.0000000000000001
            )

            powerSum += power

            logSum += log(power)

            count += 1
        }

        guard count > 0, powerSum > 0 else {
            return 0
        }

        let geometricMean =
            exp(logSum / count)

        let arithmeticMean =
            powerSum / count

        return min(
            max(geometricMean / arithmeticMean, 0),
            1
        )
    }
}

