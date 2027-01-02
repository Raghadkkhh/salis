//
//  MountainExercise.swift
//  salis
//
//  Created by Jumanah on 18/07/1448 AH.
//

import Foundation

// One forward hill per attempt. Progress records attempts, not clinical success.
enum MountainPhase: String, Equatable {
    case waiting, air, verifying, retry, speaking, crest, descending, finished
}

struct MountainSignal: Sendable, Equatable {
    var duration: Double = 0
    var calibrated = false
    var air = false
    var voice = false
    var activity = false
    var rmsDB = -95.0
    var airDB = -95.0
    var noiseDB = -95.0
    var airNoiseDB = -95.0
    var periodicity = 0.0
    var frameCount = 0
    var airEvidence = false
    var earlyAirEvidence = false
}

// Pure model; no dependence on transcription or timers for word length.
struct MountainExercise: Equatable {
    private(set) var word = "أمل"
    mutating func setPracticeWord(_ value: String) { word = value }
    let total = 5
    static let span = 0.8
    private(set) var completed = 0
    private(set) var phase: MountainPhase = .waiting
    private(set) var position = 0.0
    private(set) var observedAir = false
    private var target = 0.0
    private var velocity = 0.0
    private var voicedTime = 0.0
    private var quietTime = 0.0
    private var descentTime = 0.0
    private var descentStart = 0.0
    // Separate new breath evidence; never reuse the preceding onset.
    private var crestArrived = false
    private var crestBreathDuration = 0.0
    private var crestBreathGap = 0.0
    private var crestWaitTime = 0.0
    private var descentBreathTailPending = false
    private var airRearmed = true
    private var rearmQuiet = 0.0
    private var lastAir = false
    private var lastVoice = false
    private var pauseAllowance = 1.05
    private var minimumAirDuration = 0.099
    // E2: four independent 20 ms candidate frames, never a single spike.
    private var requiredAirDuration: Double {
        naturalOnsetTrial ? min(minimumAirDuration, 0.079) : minimumAirDuration
    }
    private var adaptiveAirTrial = false
    private var naturalOnsetTrial = false
    private(set) var consecutiveUncertain = 0
    mutating func setNaturalOnsetTrial(_ enabled: Bool) {
        naturalOnsetTrial = enabled
    }
    mutating func setAdaptiveAirTrial(_ enabled: Bool) { adaptiveAirTrial = enabled }
    mutating func setShortAirTrial(_ enabled: Bool) {
        minimumAirDuration = enabled ? 0.059 : 0.099
    }
    private var airDuration = 0.0
    private var airGap = 0.0
    private var airLevels: [Double] = []
    private var onsetLevels: [Double] = []
    private var onsetTimes: [Double] = []
    private var onsetTime = 0.0
    private var onsetVoicedTime = 0.0
    private var retryQuiet = 0.0
    // Keep only the short visual transition; never reuse the preceding onset.
    private var transitionFrames: [MountainSignal] = []
    private var transitionOverflow = false
    private(set) var strategyNote = ""
    private(set) var onsetDebug = ""

    // An attempt boundary is a heuristic, never a clinical assessment.
    mutating func setPauseAllowance(_ seconds: Double) {
        pauseAllowance = max(0.9, min(2.2, seconds))
    }

    mutating func resume(completed count: Int) {
        guard count > 0, count < total else { return }
        completed = count
        position = Double(count)
        target = Double(count)
        velocity = 0
        phase = .waiting
    }

    var progress: Double { Double(completed) / Double(total) }

    // Read-only presentation values. Never used by the acoustic gate or movement.
    var guidanceAirProgress: Double {
        min(1, max(0, airDuration / requiredAirDuration))
    }
    // Visual-only debounce so prompts do not flicker between phonemes.
    var guidanceQuietPause: Bool { quietTime >= 0.25 }
    var guidanceAwaitingInhale: Bool { phase == .crest && crestArrived }
    var guidanceInhaleProgress: Double {
        min(1, max(0, crestBreathDuration / requiredAirDuration))
    }
    var guidanceInhaleConfirmed: Bool { crestBreathConfirmed }
    private var crestBreathConfirmed: Bool { crestBreathDuration >= requiredAirDuration }
    var guidanceInhaleWaitingLong: Bool { crestWaitTime >= 3.0 }

    private var base: Double { Double(completed) }

    private mutating func clearEvidence() {
        airDuration = 0
        airGap = 0
        airLevels.removeAll(keepingCapacity: true)
        onsetLevels.removeAll(keepingCapacity: true)
        onsetTimes.removeAll(keepingCapacity: true)
        onsetTime = 0
        onsetVoicedTime = 0
        retryQuiet = 0
        observedAir = false
    }

    private mutating func uncertain(_ why: String) {
        phase = .retry
        if naturalOnsetTrial {
            // Unconfirmed attempts never force a pause.
            consecutiveUncertain = min(consecutiveUncertain + 1, 2)
        }
        strategyNote = why
        clearEvidence()
        // No change to progress or forward position. No penalty.
    }

    private mutating func validateOnset(_ frame: MountainSignal, _ rawVoice: Bool, _ dt: Double) {
        onsetTime += dt
        if rawVoice {
            onsetLevels.append(frame.rmsDB)
            onsetTimes.append(onsetTime)
            onsetVoicedTime += dt
        }
        guard onsetTime >= 0.139 else { return }
        // Allow brief gaps in gentle/hesitant starts, without waiving evidence.
        if naturalOnsetTrial && onsetVoicedTime < 0.079 && onsetTime < 0.259 { return }
        guard onsetVoicedTime >= 0.079, let first = onsetLevels.first,
              let peak = onsetLevels.max(), !airLevels.isEmpty else {
            uncertain("onset_unresolved")
            return
        }
        let airSorted = airLevels.sorted()
        let airMedian = airSorted[airSorted.count / 2]
        let initialJump = first - airMedian
        let totalRise = peak - first
        let jumps = zip(onsetLevels.dropFirst(), onsetLevels).map { pair in pair.0 - pair.1 }
        let biggestStep = jumps.max() ?? 0
        onsetDebug = String(format: "air=%.1f first=%.1f rise=%.1f jump=%.1f step=%.1f",
                            airMedian, first, totalRise, initialJump, biggestStep)
        if naturalOnsetTrial, let firstTime = onsetTimes.first {
            // Approximate relative envelope rise, NOT the paper's validated dT.
            let index = onsetLevels.firstIndex { $0 >= first + 10 }
            if let index {
                onsetDebug += String(format: " rise10dB_ms=%.0f", (onsetTimes[index] - firstTime) * 1000)
            } else {
                onsetDebug += " rise10dB_ms=unobserved"
            }
        }
        // Provisional acoustic pattern: audible precursor + connected
        // gradual rise. These are technical thresholds, not medical cutoffs.
        let gentleRise = totalRise >= 2.5 || (first <= frame.noiseDB + 12 && initialJump <= 8)
        let connected = initialJump <= 22 && biggestStep <= 12
        guard gentleRise && connected else {
            uncertain("onset_not_confirmed")
            return
        }
        phase = .speaking
        consecutiveUncertain = 0
        strategyNote = "air_and_onset_candidate"
        observedAir = true
        voicedTime = onsetVoicedTime
        quietTime = 0
        target = max(target, base + 0.040)
    }

    mutating func receive(_ frame: MountainSignal) {
        guard frame.calibrated, frame.duration > 0 else { return }
        let dt = min(frame.duration, 0.08)
        let rawVoice = frame.voice || (frame.periodicity >= 0.68 &&
            frame.rmsDB >= frame.noiseDB + 3)
        let airSignal = frame.air || (adaptiveAirTrial && frame.airEvidence) ||
            (naturalOnsetTrial && frame.earlyAirEvidence)
        lastAir = airSignal
        lastVoice = rawVoice
        if phase == .finished { return }
        if phase == .crest {
            // Listen only to fresh frames after the utterance's end boundary.
            // The same existing air classification and duration are used;
            // an acoustic air candidate cannot establish airflow direction.
            guard !crestBreathConfirmed else { return }
            let tilt = frame.rmsDB - frame.airDB
            let candidate = airSignal && !rawVoice && tilt >= 1.5 && tilt <= 20
            if candidate {
                if crestBreathGap > 0.10 { crestBreathDuration = 0 }
                crestBreathGap = 0
                crestBreathDuration = min(requiredAirDuration, crestBreathDuration + dt)
            } else if rawVoice {
                crestBreathDuration = 0
                crestBreathGap = 0
            } else {
                crestBreathGap = min(0.12, crestBreathGap + dt)
                if crestBreathGap > 0.10 { crestBreathDuration = 0 }
            }
            return
        }
        if phase == .descending {
            // Do not replay the inhalation that unlocked descent as the
            // next word's exhalation. Start buffering after its quiet boundary.
            if descentBreathTailPending {
                if !airSignal && !rawVoice { descentBreathTailPending = false }
                return
            }
            if naturalOnsetTrial && !transitionOverflow {
                if transitionFrames.count < 250 {
                    transitionFrames.append(frame)
                } else {
                    // Fail closed if this transition is anomalously long.
                    transitionOverflow = true
                    transitionFrames.removeAll(keepingCapacity: true)
                }
            }
            return
        }

        if phase == .retry {
            // E: a fresh candidate after an actual quiet boundary can begin
            // collecting evidence immediately. No voice-only escape and no
            // borrowing evidence from a rejected utterance.
            let tilt = frame.rmsDB - frame.airDB
            // Weak fluctuations near the room floor need not keep retry locked.
            // This affects rearming only; it cannot earn progress.
            let nearAmbient = !rawVoice && !frame.air &&
                frame.rmsDB <= frame.noiseDB + 4.0
            let freshCandidate = airSignal && !rawVoice && !nearAmbient &&
                tilt >= 1.5 && tilt <= 20
            if naturalOnsetTrial && retryQuiet >= 0.119 && freshCandidate {
                phase = .waiting
                clearEvidence()
                airRearmed = true
                // Fall through so the first candidate frame is not lost.
            } else {
                if (!frame.activity && !airSignal && !rawVoice) ||
                    (naturalOnsetTrial && nearAmbient) {
                    retryQuiet += dt
                    if retryQuiet >= 0.32 {
                        phase = .waiting
                        clearEvidence()
                        airRearmed = true
                    }
                } else { retryQuiet = 0 }
                return
            }
        }

        if !airRearmed {
            if !airSignal && !rawVoice {
                rearmQuiet += dt
                if rearmQuiet >= 0.12 { airRearmed = true }
            } else { rearmQuiet = 0 }
        }

        if phase == .waiting || phase == .air {
            if rawVoice {
                // STRICT: ordinary speech cannot initiate an ascent.
                guard airRearmed, airDuration >= requiredAirDuration, airGap <= 0.50 else {
                    onsetDebug = String(format: "airDuration=%.2f airGap=%.2f", airDuration, airGap)
                    uncertain("voice_without_air")
                    return
                }
                phase = .verifying
                onsetLevels.removeAll(keepingCapacity: true)
                onsetTimes.removeAll(keepingCapacity: true)
                onsetTime = 0; onsetVoicedTime = 0
                validateOnset(frame, rawVoice, dt)
                return
            }

            // Require a sustained candidate with high-band energy and
            // low periodicity. Reject the most broadband impulsive bursts.
            let tilt = frame.rmsDB - frame.airDB
            let candidate = airRearmed && airSignal && tilt >= 1.5 && tilt <= 20
            if candidate {
                if airGap > 0.10 && (!adaptiveAirTrial || airDuration < requiredAirDuration) {
                    airDuration = 0; airLevels.removeAll()
                }
                airGap = 0
                airDuration = min(0.6, airDuration + dt)
                airLevels.append(frame.rmsDB)
                if airLevels.count > 30 { airLevels.removeFirst() }
                if airDuration >= requiredAirDuration {
                    phase = .air
                    observedAir = true
                    strategyNote = ""
                }
            } else {
                airGap += dt
                if airGap > 0.50 {
                    clearEvidence()
                    phase = .waiting
                }
            }
            // Air is acknowledged visually; it does not advance the path
            // until the connected onset is captured.
            return
        }

        if phase == .verifying {
            validateOnset(frame, rawVoice, dt)
            return
        }

        guard phase == .speaking else { return }
        if rawVoice {
            voicedTime += dt
            quietTime = 0
        } else { quietTime += dt }
        let likelyConsonant = frame.air && quietTime <= 0.16 &&
            frame.rmsDB >= frame.noiseDB + 22
        if rawVoice || likelyConsonant {
            let remaining = max(0, base + 0.392 - target)
            target += remaining * (1 - exp(-dt / 0.85))
        }
        if voicedTime >= 0.06 && quietTime >= pauseAllowance {
            transitionFrames.removeAll(keepingCapacity: true)
            transitionOverflow = false
            crestArrived = false
            crestBreathDuration = 0
            crestBreathGap = 0
            crestWaitTime = 0
            descentBreathTailPending = false
            phase = .crest
            target = base + 0.4
        }
    }

    mutating func tick(_ delta: Double) {
        let dt = min(max(delta, 0), 0.05)
        guard dt > 0, phase != .finished else { return }
        if phase == .descending {
            descentTime += dt
            let duration = completed == total ? 1.65 : 2.15
            let u = min(1, descentTime / duration)
            let smooth = u * u * (3 - 2*u)
            let end = completed == total ? Double(total - 1) + Self.span : Double(completed)
            position = descentStart + (end - descentStart) * smooth
            if u >= 1 {
                position = end
                target = end
                velocity = 0
                // The previous utterance has already passed its end boundary.
                // Re-evaluate any new sounds in chronological order after
                // the animation, using the same strict onset gate.
                let replayAllowed = naturalOnsetTrial && !transitionOverflow && !descentBreathTailPending
                let replay = replayAllowed && completed < total ? transitionFrames : []
                transitionFrames.removeAll(keepingCapacity: true)
                transitionOverflow = false
                clearEvidence()
                strategyNote = ""
                onsetDebug = ""
                airRearmed = replayAllowed || (!lastAir && !lastVoice)
                crestArrived = false
                crestBreathDuration = 0
                crestBreathGap = 0
                crestWaitTime = 0
                descentBreathTailPending = false
                rearmQuiet = 0
                voicedTime = 0
                quietTime = 0
                phase = completed == total ? .finished : .waiting
                for frame in replay { receive(frame) }
            }
            return
        }

        let remaining = max(0, target - position)
        if remaining > 0.0001 {
            let acceleration = 1.05
            let ideal = min(0.33, sqrt(2 * acceleration * remaining))
            let dv = min(abs(ideal - velocity), acceleration * dt)
            velocity += ideal >= velocity ? dv : -dv
            position += min(remaining, max(0, velocity) * dt)
        } else {
            position = target
            velocity = 0
        }
        // Award the star once on reaching the crest, then wait for fresh breath.
        // This does not alter the ascent, the speech gate or the descent curve.
        if phase == .crest && position >= target - 0.001 {
            position = target
            velocity = 0
            if !crestArrived {
                crestArrived = true
                completed += 1
            }
            if crestBreathConfirmed {
                descentStart = position
                descentTime = 0
                descentBreathTailPending = lastAir
                phase = .descending
            } else {
                // Presentation timer only: never starts descent automatically.
                crestWaitTime = min(3.0, crestWaitTime + dt)
            }
        }
    }
}

// Streaming, inexpensive 20 ms windows; calibrated relative to room noise.
// "air" is an acoustic candidate, not an airflow/direction measurement.
final class MountainSignalGate {
    private var rate = 0.0
    private var samplesInWindow = 0
    private var sum = 0.0
    private var highSum = 0.0
    private var last = 0.0
    private var high = 0.0
    private var low = 0.0
    private var reduced: [Double] = []
    private var decimationPhase = 0
    private var count = 0
    private var initial: [(Double, Double)] = []
    private var ambient: [(Double, Double)] = []
    private var floor = -80.0
    private var airFloor = -85.0
    private var voiceAttack = 0.0
    private var airAttack = 0.0
    private var release = 0.0
    private var voiceState = false
    private var airState = false
    private var boost = 0.0
    private var startupQuantile = 0.65
    private var gentleAirMode = false
    func setGentleAirMode(_ enabled: Bool) { gentleAirMode = enabled }
    func setRobustStartup(_ enabled: Bool) {
        startupQuantile = enabled ? 0.25 : 0.65
    }

    func sensitivity(_ value: Double) { boost = min(4, max(0, value)) }

    private func db(_ energy: Double, _ n: Int) -> Double {
        max(-95, 10 * log10(max(energy / Double(max(n, 1)), 1e-12)))
    }
    private func percentile(_ values: [Double], _ p: Double) -> Double {
        let s = values.sorted()
        return s[Int(Double(s.count - 1) * p)]
    }

    func process(_ input: [Float], sampleRate: Double) -> [MountainSignal] {
        guard sampleRate >= 8000, sampleRate.isFinite else { return [] }
        if rate != sampleRate {
            rate = sampleRate
            samplesInWindow = 0; sum = 0; highSum = 0
            last = 0; high = 0; low = 0
            reduced.removeAll(); decimationPhase = 0; count = 0
            initial.removeAll(); ambient.removeAll()
            floor = -80; airFloor = -85
            voiceAttack = 0; airAttack = 0; release = 0
            voiceState = false; airState = false
        }
        let window = max(1, Int(rate * 0.02))
        let dt = Double(window) / rate
        let stride = max(1, Int(rate / 8000))
        let reducedRate = rate / Double(stride)
        let historySize = Int(reducedRate * 0.045)
        let hpAlpha = exp(-2 * Double.pi * 45 / rate)
        let lpAlpha = exp(-2 * Double.pi * 1000 / rate)
        var result: [MountainSignal] = []

        for raw in input {
            let x = raw.isFinite ? Double(raw) : 0
            high = hpAlpha * (high + x - last)
            last = x
            low = lpAlpha * low + (1 - lpAlpha) * high
            let upper = high - low
            sum += high * high
            highSum += upper * upper
            samplesInWindow += 1
            if decimationPhase == 0 { reduced.append(high) }
            decimationPhase = (decimationPhase + 1) % stride

            guard samplesInWindow == window else { continue }
            if reduced.count > historySize { reduced.removeFirst(reduced.count - historySize) }
            let energyDB = db(sum, window)
            let upperDB = db(highSum, window)
            sum = 0; highSum = 0; samplesInWindow = 0; count += 1

            // 600 ms in the game itself; no separate preparation screen.
            if count <= 30 {
                initial.append((energyDB, upperDB))
                if count == 30 {
                    floor = percentile(initial.map { $0.0 }, startupQuantile)
                    airFloor = percentile(initial.map { $0.1 }, startupQuantile)
                    initial.removeAll()
                }
                result.append(MountainSignal(duration: dt, rmsDB: energyDB,
                    airDB: upperDB, noiseDB: floor, airNoiseDB: airFloor, frameCount: count))
                continue
            }

            // E2: relative sensitivity only, not a loudness reward.
            let contrast = gentleAirMode ? 4.5 : 6.0
            let voiceThreshold = max(-88, floor + max(3, contrast - boost))
            let airThreshold = max(-90, airFloor + max(3, contrast - boost))
            let voiceContrast = energyDB >= voiceThreshold
            let airContrast = upperDB >= airThreshold &&
                energyDB >= max(-90, floor + max(1.5, 3 - boost * 0.35))
            let weakAirContrast = gentleAirMode &&
                upperDB >= max(-90, airFloor + 3.0) &&
                energyDB >= max(-90, floor + 1.5)
            var periodicity = 0.0

            if (voiceContrast || airContrast || weakAirContrast) && reduced.count >= Int(reducedRate * 0.025) {
                let a = max(2, Int(reducedRate / 420))
                let b = min(reduced.count / 2, Int(reducedRate / 70))
                if a <= b {
                    let mean = reduced.reduce(0, +) / Double(reduced.count)
                    for lag in a...b {
                        var dot = 0.0, e1 = 0.0, e2 = 0.0
                        for i in lag..<reduced.count {
                            let x = reduced[i] - mean
                            let y = reduced[i-lag] - mean
                            dot += x*y; e1 += x*x; e2 += y*y
                        }
                        if e1*e2 > 1e-20 { periodicity = max(periodicity, dot / sqrt(e1*e2)) }
                    }
                }
            }

            let v = voiceContrast && periodicity >= 0.68
            let a = airContrast && periodicity < 0.60
            let tilt = energyDB - upperDB
            let softAir = weakAirContrast && periodicity < 0.50 &&
                tilt >= 1.5 && tilt <= 20 && energyDB <= floor + 22
            voiceAttack = v ? min(0.20, voiceAttack + dt) : max(0, voiceAttack - 2*dt)
            airAttack = a ? min(0.20, airAttack + dt) : max(0, airAttack - 2*dt)
            voiceState = v && voiceAttack >= 0.059
            airState = a && airAttack >= 0.079

            // Brief nonperiodic segments between voiced sounds remain part
            // of the utterance. Background alone is never a movement signal.
            let earlyAir = gentleAirMode && a && tilt >= 1.5 && tilt <= 20
            let activity = voiceState || airState || (voiceContrast && periodicity >= 0.58)
            release = activity ? 0 : release + dt
            // Never train the ambient floor on a plausible weak-air precursor
            // or a periodic voice that has not yet passed its attack gate.
            let protectedSignal = activity || softAir || earlyAir ||
                (gentleAirMode && v)
            if !protectedSignal {
                ambient.append((energyDB, upperDB))
                if ambient.count >= 20 {
                    let n = percentile(ambient.map { $0.0 }, 0.35)
                    let h = percentile(ambient.map { $0.1 }, 0.35)
                    // Downward changes adapt quickly. Increase slowly only
                    // during unconfirmed audio, not during speech/breath.
                    floor += (n - floor) * (n < floor ? 0.45 : 0.10)
                    airFloor += (h - airFloor) * (h < airFloor ? 0.45 : 0.10)
                    ambient.removeAll(keepingCapacity: true)
                }
            } else if gentleAirMode {
                ambient.removeAll(keepingCapacity: true)
            }

            result.append(MountainSignal(duration: dt, calibrated: true,
                air: airState, voice: voiceState, activity: activity,
                rmsDB: energyDB, airDB: upperDB, noiseDB: floor,
                airNoiseDB: airFloor, periodicity: periodicity, frameCount: count, airEvidence: softAir, earlyAirEvidence: earlyAir))
        }
        return result
    }
}


// Practice content only. No acoustic threshold, duration or scoring changes.
enum MountainWordBank {
    static let levels: [[String]] = [
        // Level 1: أصوات الحركات والهمزة
        ["أمل", "أماني", "إيمان", "أسامة", "أولوية", "إنجاز", "اجتماع", "إنسان"],
        // Level 2: أصوات احتكاكية وهوائية
        ["هالة", "هوية", "هدف", "سلام", "سوق", "شاي", "شعور", "شغف", "فرصة", "فكر", "فيل"],
        // Level 3: أصوات أنفية وجانبية وانزلاقية
        ["ماء", "موعد", "مناقشة", "مشاركة", "مسؤولية", "مستقبل", "مشروع", "مهارة", "نور", "نجاح", "نتيجة", "لياقة", "لغة", "يوم"],
        // Level 4: أصوات انفجارية
        ["مقابلة", "تقديم", "تطوير", "تجربة", "تدريب", "قرار", "قيادة", "قمر", "كتاب", "تواصل", "دافع", "بيت"],
        // Level 5: كلمات أطول ومتنوعة
        ["استقلال", "استراتيجية", "استمرارية", "مستشفى", "اجتماعات", "اختصاصي", "استكشاف", "انتخابات", "استخدامات"],
    ]
    static let words: [String] = levels.flatMap { $0 }
    static func word(at index: Int) -> String {
        words[max(0, index) % words.count]
    }
    static func next(after index: Int) -> Int {
        (max(0, index) % words.count + 1) % words.count
    }
}

