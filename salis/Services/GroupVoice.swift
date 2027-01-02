//
//  GroupVoice.swift
//  salis
//
//  Voice inside the group games, without FaceTime.
//  Apple's old Game Center voice (GKVoiceChat) is deprecated and broken, so we send the mic
//  ourselves over the same Game Center match:
//  mic → 8 kHz mono 16-bit (phone-call quality) → small packets (unreliable, so a late one is skipped, not waited for)
//  → each phone plays every other player on its own player node.
//  Voice processing on the mic removes the echo of the speaker.
//

import AVFAudio
import GameKit

nonisolated final class GroupVoice: @unchecked Sendable {

    static let shared = GroupVoice()

    /// First byte of a voice packet. Game messages are JSON and start with "{".
    static let packetTag: UInt8 = 0x01
    /// 320 samples = 640 bytes (20 ms at 16 kHz), under Game Center's limit for unreliable data.
    static let samplesPerPacket = 640   // at most 40 ms (1280 bytes) per piece (a mic piece is ~21 ms)

    /// A fresh engine for every room, dropped on leave (detaching nodes one by one can crash).
    private var engine: AVAudioEngine?
    private let wireFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16_000,
                                           channels: 1, interleaved: true)!
    private let playFormat = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
    private var converter: AVAudioConverter?
    private var playersByID: [String: AVAudioPlayerNode] = [:]
    /// Player nodes made before the engine starts. Adding a node to a running engine
    /// with voice processing on stops the whole engine (no mic, no sound), so we never do.
    private var freeNodes: [AVAudioPlayerNode] = []
    /// How many voice pieces wait to be played for each person. Their own lock: Apple calls
    /// a piece's "done" handler from its audio thread, sometimes while `lock` is held.
    private var queued: [ObjectIdentifier: Int] = [:]
    private let queueLock = NSLock()
    /// Wait for this many pieces (5 × 20 ms = 100 ms) before playing someone, and again
    /// whenever their voice runs out, so a late piece doesn't cut the sound. Fewer = less delay.
    private let startAfter = 6   // each mic piece is about 21 ms: ~130 ms collected before playing
    /// More waiting than this (15 × 20 ms = 300 ms) and new pieces are dropped, so the voice
    /// never falls further and further behind (the delay heard at home).
    private let maxQueued = 16   // ~340 ms behind: skip pieces to catch up
    /// Others' voices are played this many times louder (call mode plays quietly).
    private let loudness: Float = 2.5
    /// The boost used for each person's voice right now (see `receive`).
    private var gains: [String: Float] = [:]
    private let lock = NSLock()
    private weak var match: GKMatch?
    private var isRunning = false
    /// The mic buttons set this. Off: nothing is sent (the others hear nothing).
    private var micOn = false
    private var sentCount = 0
    private var tapCount = 0
    private var lastSpoke = Date.distantPast
    private var gotCount = 0
    /// When each player was last loud (key: Game Center id, or `meKey` for me).
    private var lastLoud: [String: Date] = [:]
    static let meKey = "me"
    /// Louder than this (0...1) counts as talking.
    private let talkLevel: Float = 0.03
    /// When a voice piece last came in from anyone. Phones send only while someone talks,
    /// so any piece means someone is talking (even quietly, below `talkLevel`).
    private var lastHeard = Date.distantPast

    /// Who talked in the last half second.
    func speakingPlayers() -> [String] {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        return lastLoud.filter { now.timeIntervalSince($0.value) < 0.5 }.map(\.key)
    }

    /// Another player was loud in the last 0.3 s.
    private func othersTalking() -> Bool {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        return now.timeIntervalSince(lastHeard) < 0.6
    }

    private func noteLevel(_ level: Float, for key: String) {
        guard level > talkLevel else { return }
        lock.lock(); lastLoud[key] = Date(); lock.unlock()
    }

    // MARK: Start / stop

    func start(match: GKMatch) {
        lock.lock(); self.match = match; lock.unlock()
        guard !isRunning else { return }
        Task {
            if AVAudioApplication.shared.recordPermission == .undetermined {
                _ = await AVAudioApplication.requestRecordPermission()
            }
            self.lock.lock(); let stillInRoom = self.match != nil; self.lock.unlock()
            if stillInRoom { self.startEngine() }   // left while asking for the mic: don't start
        }
    }

    func stop() {
        lock.lock()
        match = nil
        lastLoud = [:]
        let engine = self.engine
        self.engine = nil
        playersByID = [:]
        freeNodes = []
        queueLock.lock(); queued = [:]; queueLock.unlock()
        let wasRunning = isRunning
        isRunning = false
        lock.unlock()
        guard wasRunning, let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        print("🎙️ GroupVoice: stopped")
    }

    func setMicOn(_ on: Bool) {
        lock.lock(); micOn = on; lock.unlock()
        print("🎙️ GroupVoice: mic \(on ? "ON" : "OFF")")
    }

    private func startEngine() {
        let session = AVAudioSession.sharedInstance()
        do {
            // Mode .videoChat: the same as a call (the mic works on every phone, as with .voiceChat),
            // but Apple sends the sound to the loud speaker, not the small call speaker at the top.
            try session.setCategory(.playAndRecord, mode: .videoChat,
                                    options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
            print("🎙️ GroupVoice: sound goes to \(session.currentRoute.outputs.map(\.portName))")
        } catch {
            print("🎙️ GroupVoice: audio session failed \(error.localizedDescription)")
            return
        }
        // No Apple voice processing: on some phones it stopped the engine or kept the mic silent
        // (seen in the logs). The solo games use the mic the same plain way and work on every phone.
        // Echo is kept out below instead: while someone else talks, my phone doesn't send.
        let engine = AVAudioEngine()

        let input = engine.inputNode
        let micFormat = input.outputFormat(forBus: 0)
        converter = AVAudioConverter(from: micFormat, to: wireFormat)
        // Voice processing needs the speaker side in the graph from the start
        // (without it: "auou/vpio render err -1" over and over)
        _ = engine.mainMixerNode
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: nil)
        // The mic only gives sound when something pulls it through the graph.
        // A silent mixer does that without playing my own voice back to me.
        let sink = AVAudioMixerNode()
        engine.attach(sink)
        engine.connect(input, to: sink, format: micFormat)
        engine.connect(sink, to: engine.mainMixerNode, format: nil)
        sink.outputVolume = 0
        print("🎙️ GroupVoice: mic format \(micFormat.sampleRate)Hz, \(micFormat.channelCount) channel(s)")
        // One player node for each other person (up to 5), all in the graph before start
        var pool: [AVAudioPlayerNode] = []
        for _ in 0..<5 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: playFormat)
            pool.append(node)
        }
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange,
                                               object: engine, queue: nil) { [weak self, weak engine] _ in
            print("🎙️ GroupVoice: engine changed (\(engine?.isRunning == true ? "still running" : "NOT running"))")
            guard let engine else { return }
            // Apple stops the engine when the audio setup changes (route, Game Center, Siri…):
            // start it again so the mic and the voices keep going.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self?.restart(engine) }
        }
        engine.prepare()
        do {
            try engine.start()
            restarts = 0
            loudSpeaker()
            listen(to: engine)
            checkMic(engine, tries: 3)
            lock.lock()
            self.engine = engine
            freeNodes = pool
            isRunning = true
            lock.unlock()
            print("🎙️ GroupVoice: started")
        } catch {
            print("🎙️ GroupVoice: engine failed \(error.localizedDescription)")
        }
    }

    private var restarts = 0

    /// Starting the engine moves the sound back to the small call speaker on some phones,
    /// so after each start we send it to the loud speaker again (not when headphones are in).
    private func loudSpeaker() {
        let session = AVAudioSession.sharedInstance()
        let headphones: Set<AVAudioSession.Port> = [.headphones, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .airPlay, .carAudio, .usbAudio]
        let set = {
            let outputs = session.currentRoute.outputs
            guard !outputs.contains(where: { headphones.contains($0.portType) }) else { return }
            // Already on the loud speaker: don't set it again. Each change stops the engine for a
            // moment, and a voice arriving right then crashed the app (seen in Xcode).
            guard !outputs.contains(where: { $0.portType == .builtInSpeaker }) else { return }
            try? session.overrideOutputAudioPort(.speaker)
        }
        set()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            set()
            print("🎙️ GroupVoice: after start, sound goes to \(session.currentRoute.outputs.map(\.portName))")
        }
    }

    /// On some phones the mic gives nothing until the engine is started a second time
    /// (seen in the logs: no "mic gives sound" while the engine runs). If no sound came in
    /// half a second, stop and start it again, up to `tries` times.
    private func checkMic(_ engine: AVAudioEngine, tries: Int) {
        let before = tapCount
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, tries > 0 else { return }
            self.lock.lock(); let current = self.engine, running = self.isRunning; self.lock.unlock()
            guard running, current === engine, self.tapCount == before else { return }   // sound is coming
            print("🎙️ GroupVoice: mic silent, starting the engine again")
            // Under the lock: a voice arriving now must not play on an engine that is stopping
            self.lock.lock(); engine.stop(); self.lock.unlock()
            self.restart(engine)
            self.checkMic(engine, tries: tries - 1)
        }
    }

    /// The mic tap goes on after the engine starts (and again after a restart):
    /// on some phones a tap put on before start never gets any sound with voice processing on.
    private func listen(to engine: AVAudioEngine) {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        converter = AVAudioConverter(from: format, to: wireFormat)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.send(buffer)
        }
        print("🎙️ GroupVoice: listening to the mic (\(format.sampleRate)Hz)")
    }

    private func restart(_ stopped: AVAudioEngine) {
        lock.lock()
        let current = engine, running = isRunning
        let nodes = Array(playersByID.values) + freeNodes
        lock.unlock()
        guard running, current === stopped, !stopped.isRunning, restarts < 20 else { return }
        restarts += 1
        do {
            lock.lock(); defer { lock.unlock() }   // no voice plays while the engine starts again
            try stopped.start()
            _ = nodes   // they start again on their next voice
            listen(to: stopped)
            loudSpeaker()
            print("🎙️ GroupVoice: started again (\(restarts))")
        } catch {
            print("🎙️ GroupVoice: start again failed \(error.localizedDescription)")
        }
    }

    // MARK: Mic → others

    private func send(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); let match = match, micOn = micOn; lock.unlock()
        tapCount += 1
        if tapCount % 200 == 1 {
            print("🎙️ GroupVoice: mic gives sound (\(tapCount)) micOn=\(micOn) match=\(match != nil) converter=\(converter != nil) format=\(buffer.format.sampleRate)Hz")
        }
        guard micOn, let match, let converter else { return }
        sentCount += 1
        if sentCount % 100 == 1 { print("🎙️ GroupVoice: sending voice (\(sentCount) buffers so far)") }

        let ratio = wireFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 16
        guard let out = AVAudioPCMBuffer(pcmFormat: wireFormat, frameCapacity: capacity) else { return }
        var given = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if given { status.pointee = .noDataNow; return nil }
            given = true
            status.pointee = .haveData
            return buffer
        }
        guard error == nil, out.frameLength > 0, let samples = out.int16ChannelData?[0] else { return }

        var sum: Float = 0
        for i in 0..<Int(out.frameLength) { let v = Float(samples[i]) / 32768; sum += v * v }
        let level = (sum / Float(max(out.frameLength, 1))).squareRoot()
        noteLevel(level, for: Self.meKey)
        // Silence is not sent (less data on the network = less cutting). Keep sending for
        // half a second after the last word so the ends of words are not cut.
        // One talks at a time (like a walkie-talkie): while someone else is heard, my mic only
        // picks up their voice from my speaker, so nothing is sent (no echo, tested at home).
        // It waits a little after they stop, until their last words finish playing here.
        if othersTalking() { return }
        if level > talkLevel / 2 { lastSpoke = Date() }
        guard Date().timeIntervalSince(lastSpoke) < 0.8 else { return }   // short pauses between words keep going

        // Small packets: Game Center drops unreliable data over about 1000 bytes when the phones
        // are on different networks (one at home, one on 5G), so a big packet never arrives.
        var start = 0
        let total = Int(out.frameLength)
        while start < total {
            let count = min(Self.samplesPerPacket, total - start)
            var packet = Data([Self.packetTag])
            packet.append(UnsafeBufferPointer(start: samples + start, count: count))
                // Reliable: no piece is lost on a weak network (with unreliable, lost pieces made the
                // voice come word by word). A little more delay, but the sentence arrives whole.
                do { try match.sendData(toAllPlayers: packet, with: .reliable) }
            catch { if sentCount % 100 == 1 { print("🎙️ GroupVoice: send failed \(error.localizedDescription)") } }
            start += count
        }
    }

    // MARK: Others → speaker

    /// A voice packet from another phone (without the first tag byte).
    func receive(_ payload: Data, from playerID: String) {
        let count = payload.count / 2
        gotCount += 1
        if gotCount % 100 == 1 { print("🎙️ GroupVoice: got voice from \(playerID) (\(gotCount) packets so far)") }
        guard count > 0, let buffer = AVAudioPCMBuffer(pcmFormat: playFormat, frameCapacity: AVAudioFrameCount(count)),
              let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count)
        var sum: Float = 0
        var raw16 = [Float](repeating: 0, count: count)
        payload.withUnsafeBytes { raw in
            for i in 0..<count {
                let v = Float(raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 32768
                raw16[i] = v
                sum += v * v
            }
        }
        // The phone's mic is quiet without Apple's call processing, so the voice was only
        // heard with the phone on the ear. Bring each voice up to a clear level (up to 25×),
        // changing the boost slowly so it doesn't pump.
        let rms = (sum / Float(count)).squareRoot()
        queueLock.lock()
        var gain = gains[playerID, default: loudness]
        // Change the boost only while someone talks (not on the quiet between words).
        if rms > 0.006 { gain += (min(25, 0.35 / rms) - gain) * 0.25 }
        gains[playerID] = gain
        queueLock.unlock()
        // Soft limit: loud parts are rounded off instead of cracking.
        for i in 0..<count { out[i] = tanh(raw16[i] * gain) }
        if gotCount % 100 == 1 { print("🎙️ GroupVoice: voice level \(rms), boost ×\(gain), sound goes to \(AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portName))") }
        noteLevel((sum / Float(count)).squareRoot(), for: playerID)
        lock.lock(); lastHeard = Date(); lock.unlock()
        // All under the lock, so leaving the room can't pull the engine away mid-way
        lock.lock(); defer { lock.unlock() }
        guard isRunning, let engine else { return }
        let node: AVAudioPlayerNode
        if let existing = playersByID[playerID] {
            node = existing
        } else if !freeNodes.isEmpty {
            node = freeNodes.removeFirst()
            playersByID[playerID] = node
        } else {
            return   // more than 5 others: no free node
        }
        if gotCount % 100 == 1 {
            print("🎙️ GroupVoice: playing (engine running=\(engine.isRunning), node playing=\(node.isPlaying))")
        }
        let key = ObjectIdentifier(node)
        queueLock.lock(); let waiting = queued[key, default: 0]; queueLock.unlock()
        guard engine.isRunning else { return }   // stopped for a moment: skip, it restarts itself
        if waiting >= maxQueued { return }   // too far behind: skip this piece to catch up
        if waiting == 0, node.isPlaying { node.pause() }   // ran out: collect a little first
        queueLock.lock(); queued[key, default: 0] += 1; let now = queued[key]!; queueLock.unlock()
        node.scheduleBuffer(buffer) { [weak self] in
            guard let self else { return }
            self.queueLock.lock(); self.queued[key, default: 1] -= 1; self.queueLock.unlock()
        }
        // play() on a stopped engine crashes the app: only when the engine really runs
        if !node.isPlaying, now >= startAfter, engine.isRunning { node.play() }
    }

    /// Someone left: stop their sound (the node goes away with the engine when we leave).
    func remove(_ id: String) {
        lock.lock(); defer { lock.unlock() }
        guard let node = playersByID.removeValue(forKey: id) else { return }
        node.stop()          // drops what was left of their voice
        if isRunning { freeNodes.append(node) }
    }
}
