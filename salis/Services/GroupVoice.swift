//
//  GroupVoice.swift
//  salis
//
//  Voice inside the group games, without FaceTime.
//  Apple's old Game Center voice (GKVoiceChat) is deprecated and broken, so we send the mic
//  ourselves over the same Game Center match:
//  mic → 16 kHz mono 16-bit → small packets (unreliable, so a late one is skipped, not waited for)
//  → each phone plays every other player on its own player node.
//  Voice processing on the mic removes the echo of the speaker.
//

import AVFAudio
import GameKit

nonisolated final class GroupVoice: @unchecked Sendable {

    static let shared = GroupVoice()

    /// First byte of a voice packet. Game messages are JSON and start with "{".
    static let packetTag: UInt8 = 0x01
    /// 400 samples = 800 bytes (25 ms), under Game Center's limit for unreliable data.
    static let samplesPerPacket = 400

    /// A fresh engine for every room, dropped on leave (detaching nodes one by one can crash).
    private var engine: AVAudioEngine?
    private let wireFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16_000,
                                           channels: 1, interleaved: true)!
    private let playFormat = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
    private var converter: AVAudioConverter?
    private var playersByID: [String: AVAudioPlayerNode] = [:]
    private let lock = NSLock()
    private weak var match: GKMatch?
    private var isRunning = false
    /// The mic buttons set this. Off: nothing is sent (the others hear nothing).
    private var micOn = false
    /// When each player was last loud (key: Game Center id, or `meKey` for me).
    private var lastLoud: [String: Date] = [:]
    static let meKey = "me"
    /// Louder than this (0...1) counts as talking.
    private let talkLevel: Float = 0.03

    /// Who talked in the last half second.
    func speakingPlayers() -> [String] {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        return lastLoud.filter { now.timeIntervalSince($0.value) < 0.5 }.map(\.key)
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
    }

    private func startEngine() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .voiceChat,
                                    options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            print("🎙️ GroupVoice: audio session failed \(error.localizedDescription)")
            return
        }
        let engine = AVAudioEngine()
        do {
            try engine.inputNode.setVoiceProcessingEnabled(true)   // no echo from the speaker
        } catch {
            print("🎙️ GroupVoice: audio session failed \(error.localizedDescription)")
            return
        }

        let input = engine.inputNode
        let micFormat = input.outputFormat(forBus: 0)
        converter = AVAudioConverter(from: micFormat, to: wireFormat)
        input.installTap(onBus: 0, bufferSize: 1024, format: micFormat) { [weak self] buffer, _ in
            self?.send(buffer)
        }
        // Voice processing needs the speaker side in the graph from the start
        // (without it: "auou/vpio render err -1" over and over)
        _ = engine.mainMixerNode
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: nil)
        engine.prepare()
        do {
            try engine.start()
            lock.lock()
            self.engine = engine
            isRunning = true
            lock.unlock()
            print("🎙️ GroupVoice: started")
        } catch {
            print("🎙️ GroupVoice: engine failed \(error.localizedDescription)")
        }
    }

    // MARK: Mic → others

    private func send(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); let match = match, micOn = micOn; lock.unlock()
        guard micOn, let match, let converter else { return }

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
        noteLevel((sum / Float(max(out.frameLength, 1))).squareRoot(), for: Self.meKey)

        // Small packets: Game Center drops unreliable data over about 1000 bytes when the phones
        // are on different networks (one at home, one on 5G), so a big packet never arrives.
        var start = 0
        let total = Int(out.frameLength)
        while start < total {
            let count = min(Self.samplesPerPacket, total - start)
            var packet = Data([Self.packetTag])
            packet.append(UnsafeBufferPointer(start: samples + start, count: count))
            try? match.sendData(toAllPlayers: packet, with: .unreliable)
            start += count
        }
    }

    // MARK: Others → speaker

    /// A voice packet from another phone (without the first tag byte).
    func receive(_ payload: Data, from playerID: String) {
        let count = payload.count / 2
        guard count > 0, let buffer = AVAudioPCMBuffer(pcmFormat: playFormat, frameCapacity: AVAudioFrameCount(count)),
              let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count)
        var sum: Float = 0
        payload.withUnsafeBytes { raw in
            for i in 0..<count {
                let v = Float(raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 32768
                out[i] = v
                sum += v * v
            }
        }
        noteLevel((sum / Float(count)).squareRoot(), for: playerID)
        // All under the lock, so leaving the room can't pull the engine away mid-way
        lock.lock(); defer { lock.unlock() }
        guard isRunning, let engine else { return }
        let node: AVAudioPlayerNode
        if let existing = playersByID[playerID] {
            node = existing
        } else {
            node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: playFormat)
            playersByID[playerID] = node
        }
        node.scheduleBuffer(buffer)
        if !node.isPlaying { node.play() }
    }

    /// Someone left: stop their sound (the node goes away with the engine when we leave).
    func remove(_ id: String) {
        lock.lock(); let node = playersByID.removeValue(forKey: id); lock.unlock()
        node?.stop()
    }
}
