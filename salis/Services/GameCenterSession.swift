//
//  GameCenterSession.swift
//  salis
//
//  Real group play with Game Center (step 1: sign in, room, lobby, start).
//  - Signs the player in to Game Center when the app opens.
//  - Puts everyone who types the same room code in the same match (GKMatchRequest.playerGroup),
//    so the room-code screen works as it is.
//  - Sends small messages between phones (who I am, start, and later the game moves).
//  Voice comes from SharePlay (GKVoiceChat is deprecated); that is a later step.
//  Without Game Center (Simulator, not signed in) the games keep their sample players.
//

import GameKit
import CryptoKit
import SwiftUI
import Observation

/// One message between phones in a group game.
enum GroupMessage: Codable {
    /// Who I am, sent when I join and when someone new arrives.
    case hello(name: String, avatar: Int, isHost: Bool)
    /// The host pressed "انطلق". `first` explains first.
    case start(first: UUID)
    /// The host closed the room: everyone leaves.
    case roomClosed
    /// I left the room: remove me from your list now (Game Center takes a while to notice).
    case bye
    /// Someone's mic is on or off (others show the muted badge).
    case mic(on: Bool, by: UUID)

    // MARK: Diwaniya
    /// Someone turned on "دور سالفة" for everyone.
    case topicsOn(by: UUID)
    /// Someone picked a topic (category raw value + index in its list).
    case topic(category: String, index: Int, by: UUID)

    // MARK: Taboo game
    /// The host picked who explains next.
    case nextTurn(explainer: UUID)
    /// Someone (not the host) pressed "كمّلوا اللعب" after the talk: asks the host to start the next turn.
    case requestNextTurn
    /// The explainer marked a right guess.
    case guess(player: UUID, word: String, forbidden: [String])
    /// The explainer's time is up.
    case turnEnd
    /// The host started a new game in the same room.
    case playAgain(first: UUID)
    /// The host left but the room stays: this player (Game Center id) is the new host.
    case newHost(id: String, name: String, leaver: String)
}

@MainActor
@Observable
final class GameCenterSession: NSObject {

    static let shared = GameCenterSession()

    enum Status: Equatable {
        case idle
        case searching      // looking for people with the same room code
        case connected      // in a match with at least one other phone
        case failed(String)
    }

    /// Signed in to Game Center on this phone.
    private(set) var isSignedIn = false
    private(set) var status: Status = .idle
    /// I made the room (or the host left and passed it to me): I see "انطلق" and can close the room.
    private(set) var isHost = false
    /// Players whose mic is off.
    private(set) var mutedIDs: Set<UUID> = []
    /// My mic (starts off in every room).
    private var micOn = false
    /// Each screen's mic button starts from this, so the lobby, my turn and their turn all agree.
    var isMicOn: Bool { micOn }
    /// Everyone in the room, me first.
    private(set) var players: [LobbyPlayer] = []
    /// Joined someone's room by its number, and after 20 seconds nobody is there
    /// (Game Center has no list of rooms, so a wrong number just waits forever).
    private(set) var nobodyFound = false
    private var joinNumber = 0
    /// The flow (room, start, host changes) listens here.
    var onMessage: ((GroupMessage) -> Void)?
    /// The game screen listens here while a game is playing.
    var onGameMessage: ((GroupMessage) -> Void)?

    private var match: GKMatch?
    /// The room I joined last, so I can look again when everyone else leaves.
    private var lastJoin: (code: String, game: GroupGame, isHost: Bool)?
    private var request: GKMatchRequest?
    /// Each phone sends a tiny "I'm here" every second. Nothing from someone for 3 seconds:
    /// their connection is weak (it shows on screen and goes away when they're back).
    static let pingTag: UInt8 = 0x02
    /// Most people in one room.
    static let maxPlayers = 6
    private var lastSeen: [String: Date] = [:]
    /// Players whose connection is weak right now (not me).
    private(set) var weakIDs: Set<UUID> = []
    /// My own connection is weak: I hear from nobody.
    private(set) var connectionWeak = false
    /// True while this phone is asking Game Center for more people for the room.
    private var isAdding = false
    /// Goes up each time a new "look for people" starts, so an old one that ends late is ignored.
    private var addingRound = 0
    /// When the current "look for people" started.
    private var addingSince = Date.distantPast
    /// The room takes new people until the host presses "انطلق" (the Diwaniya never closes).
    private var roomOpen = false
    /// Remote players by their Game Center id.
    private var others: [String: LobbyPlayer] = [:]
    /// Game Center id of the host when it is someone else (nil when I am the host).
    private var hostID: String?
    private var order: [String] = []

    // MARK: Sign in

    func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor in
                guard let self else { return }
                if let viewController { Self.present(viewController) }
                // Signed in and Game Center knows this app (an error like 5019 means it doesn't yet)
                self.isSignedIn = GKLocalPlayer.local.isAuthenticated && error == nil
                print("🎮 GameCenter: signedIn=\(self.isSignedIn) name=\(GKLocalPlayer.local.displayName) error=\(error?.localizedDescription ?? "none")")
            }
        }
    }

    private static func present(_ viewController: UIViewController) {
        let scene = UIApplication.shared.connectedScenes.first { $0.activationState == .foregroundActive } as? UIWindowScene
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        top?.present(viewController, animated: true)
    }

    // MARK: Room

    /// Joins the room for this code. Everyone with the same game and code lands in the same match.
    func join(code: String, game: GroupGame, isHost: Bool, keepMic: Bool = false) {
        guard isSignedIn, GKLocalPlayer.local.isAuthenticated else { print("🎮 GameCenter: join skipped, not signed in"); return }
        leave()
        print("🎮 GameCenter: joining group \(Self.group(code: code, game: game)) host=\(isHost)")
        lastJoin = (code, game, isHost)
        self.isHost = isHost
        if !keepMic { micOn = false }             // a new room: the mic starts off
        GroupVoice.shared.setMicOn(micOn)
        mutedIDs = micOn ? [] : [myID]
        players = [me]
        roomOpen = true
        status = .searching
        nobodyFound = false
        joinNumber += 1
        let thisJoin = joinNumber
        if !isHost {
            Task {
                try? await Task.sleep(for: .seconds(20))
                if thisJoin == joinNumber, players.count < 2 { nobodyFound = true }
            }
        }

        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = Self.maxPlayers
        request.playerGroup = Self.group(code: code, game: game)
        self.request = request

        Task {
            do {
                let match = try await GKMatchmaker.shared().findMatch(for: request)
                print("🎮 GameCenter: match found, players=\(match.players.count)")
                attach(match)
            } catch {
                print("🎮 GameCenter: findMatch failed \(error.localizedDescription)")
                if status == .searching { status = .failed("ما قدرنا نوصل للغرفة. تأكد من النت وجرب مرة ثانية.") }
            }
        }
    }

    /// "أنتظر شوي" on the "nobody found" popup: keep looking and ask again in 20 seconds.
    func keepWaiting() {
        nobodyFound = false
        let thisJoin = joinNumber
        Task {
            try? await Task.sleep(for: .seconds(20))
            if thisJoin == joinNumber, players.count < 2 { nobodyFound = true }
        }
    }

    /// Leaves the room and stops looking for people.
    func leave() {
        GroupVoice.shared.stop()
        GKMatchmaker.shared().cancel()
        match?.delegate = nil
        match?.disconnect()
        match = nil
        request = nil
        isAdding = false
        roomOpen = false
        lastSeen = [:]
        weakIDs = []
        connectionWeak = false
        others = [:]
        order = []
        hostID = nil
        players = []
        status = .idle
        nobodyFound = false
        joinNumber += 1
        isHost = false
        mutedIDs = []
    }

    /// The host closes the room: every phone leaves.
    func closeRoomForAll() {
        send(.roomClosed)
        lastJoin = nil
        leaveSoon()
    }

    /// The host leaves but the others stay: the next person becomes the host.
    func leaveRoom() {
        // A random person from those still here becomes the host
        if isHost, let next = order.randomElement(), let nextPlayer = others[next] {
            send(.newHost(id: next, name: nextPlayer.name, leaver: me.name))
        }
        send(.bye)
        lastJoin = nil
        leaveSoon()
    }

    /// Gives the last message a moment to reach the others, then leaves.
    private func leaveSoon() {
        let match = match
        self.match = nil
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            match?.delegate = nil
            match?.disconnect()
        }
        leave()
    }

    /// The host starts the game: no more people join, and every phone goes to the game.
    /// Returns who explains first (picked at random).
    @discardableResult
    func startGame() -> UUID {
        roomOpen = false
        if isAdding { GKMatchmaker.shared().cancel(); isAdding = false }
        if let match { GKMatchmaker.shared().finishMatchmaking(for: match) }
        let first = players.randomElement()?.id ?? Self.stableID(GKLocalPlayer.local.gamePlayerID)
        send(.start(first: first))
        return first
    }

    /// The mic buttons call this: mute or unmute me for everyone.
    func setMicOn(_ on: Bool) {
        micOn = on
        GroupVoice.shared.setMicOn(on)
        let id = myID
        if on { mutedIDs.remove(id) } else { mutedIDs.insert(id) }
        send(.mic(on: on, by: id))
    }

    /// My id, the same on every phone.
    var myID: UUID { Self.stableID(GKLocalPlayer.local.gamePlayerID) }

    /// Who is talking now (their voice is loud enough), me included.
    func speakingIDs() -> Set<UUID> {
        Set(GroupVoice.shared.speakingPlayers().map { $0 == GroupVoice.meKey ? myID : Self.stableID($0) })
    }

    func send(_ message: GroupMessage) {
        guard let match, let data = try? JSONEncoder().encode(message) else {
            print("🎮 GameCenter: NOT sent (no room) \(message)")
            return
        }
        print("🎮 GameCenter: sent \(message)")
        try? match.sendData(toAllPlayers: data, with: .reliable)
    }

    // MARK: Inside

    private var me: LobbyPlayer {
        let name = UserDefaults.standard.string(forKey: PlayerStorageKey.name) ?? ""
        let avatar = Avatar(storedValue: UserDefaults.standard.integer(forKey: PlayerStorageKey.avatar))
        return LobbyPlayer(id: Self.stableID(GKLocalPlayer.local.gamePlayerID),
                           name: name.isEmpty ? GKLocalPlayer.local.displayName : name,
                           isMe: true, isReady: true, avatar: avatar, isHost: isHost)
    }

    private func attach(_ match: GKMatch) {
        self.match = match
        match.delegate = self
        status = .connected
        GroupVoice.shared.start(match: match)   // everyone in the room hears each other
        sayHello()
        keepAddingPlayers()
        watchConnection(match)
    }

    /// Every second: say "I'm here", and see who hasn't been heard from for 3 seconds.
    private func watchConnection(_ match: GKMatch) {
        Task {
            while self.match === match {
                try? match.sendData(toAllPlayers: Data([Self.pingTag]), with: .unreliable)
                let now = Date()
                let quiet = Set(order.filter { now.timeIntervalSince(lastSeen[$0] ?? now) > 3 })
                let allQuiet = !order.isEmpty && quiet.count == order.count
                if connectionWeak != allQuiet { connectionWeak = allQuiet }   // nobody reaches me: it's me
                let weak = allQuiet ? [] : Set(quiet.map { Self.stableID($0) })
                if weakIDs != weak { weakIDs = weak }
                if isAdding, now.timeIntervalSince(addingSince) > 10 { restartAdding() }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// Something came from this player: they're reachable.
    private func heard(_ id: String) {
        lastSeen[id] = Date()
    }

    /// Keeps looking for more people (up to 6) until the host presses "انطلق".
    /// Only ONE phone in the room does this: when two phones each added the same newcomer,
    /// she showed on one phone for a moment and then dropped (seen with 3 phones at home).
    /// The one with the smallest Game Center id does it, so every phone agrees who it is.
    private func keepAddingPlayers() {
        guard let match, let request, roomOpen else { return }
        // A room with a host (قول بس لا تقول): the host lets people in. Seen at home: the guest
        // with the smallest id was picked instead, and a third player waited and never got in.
        // No host (the Diwaniya): the smallest Game Center id, so every phone agrees who it is.
        let iAmTheAdder: Bool
        if isHost {
            iAmTheAdder = true
        } else if hostID != nil {
            iAmTheAdder = false
        } else {
            let everyone = match.players.map(\.gamePlayerID) + [GKLocalPlayer.local.gamePlayerID]
            iAmTheAdder = everyone.min() == GKLocalPlayer.local.gamePlayerID
        }
        if !iAmTheAdder {
            if isAdding { GKMatchmaker.shared().cancel(); isAdding = false }
            return
        }
        let here = match.players.count + 1   // them + me
        guard !isAdding, here < request.maxPlayers else { return }
        // Adding people asks for how many MORE may come, not the room's total: asking for 6
        // was refused ("Constraint violation key=numPlayers value=6 max=5", seen in Xcode),
        // so nobody new ever got in. Ask for the free places left.
        let addRequest = GKMatchRequest()
        addRequest.minPlayers = 1
        addRequest.maxPlayers = request.maxPlayers - here
        addRequest.playerGroup = request.playerGroup
        isAdding = true
        addingRound += 1
        addingSince = Date()
        let round = addingRound
        print("🎮 GameCenter: looking for more people (\(match.players.count + 1) here)")
        Task {
            do {
                try await GKMatchmaker.shared().addPlayers(to: match, matchRequest: addRequest)
                print("🎮 GameCenter: someone new was added")
            } catch {
                print("🎮 GameCenter: adding stopped \(error.localizedDescription)")
            }
            guard self.match === match, round == self.addingRound else { return }   // an old round: ignore
            self.isAdding = false
            try? await Task.sleep(for: .milliseconds(300))   // short gap: whoever comes in now waits less
            self.keepAddingPlayers()   // keep the door open for the next person
        }
    }

    /// Seen at home: after the second player came in, Game Center's "add people" never ended and
    /// never took the third one, so she waited forever. Start it fresh: when someone comes in,
    /// and every 10 seconds while the room is open.
    private func restartAdding() {
        guard isAdding else { keepAddingPlayers(); return }
        GKMatchmaker.shared().cancel()
        isAdding = false
        addingRound += 1          // the cancelled one is now old
        print("🎮 GameCenter: looking again")
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            self.keepAddingPlayers()
        }
    }

    private func sayHello() {
        let me = me
        send(.hello(name: me.name, avatar: me.avatar.rawValue, isHost: isHost))
        send(.mic(on: micOn, by: myID))   // so the newcomer shows my mic right
    }

    private func receive(_ message: GroupMessage, from id: String) {
        switch message {
        case .hello(let name, let avatar, let theirHost):
            if theirHost { hostID = id; keepAddingPlayers() }   // now I know the host lets people in
            print("🎮 GameCenter: hello from \(id) → id here \(Self.stableID(id)), my id \(myID)")
            heard(id)
            if others[id] == nil {
                order.append(id)
                mutedIDs.insert(Self.stableID(id))   // muted until their mic message says otherwise
            }
            others[id] = LobbyPlayer(id: Self.stableID(id), name: name, isMe: false, isReady: true,
                                     avatar: Avatar(storedValue: avatar))
            refreshPlayers()
        case .bye:
            playerLeft(id)
        case .mic(let on, let by):
            if on { mutedIDs.remove(by) } else { mutedIDs.insert(by) }
        case .newHost(let id, _, _):
            if id == GKLocalPlayer.local.gamePlayerID { isHost = true; hostID = nil } else { hostID = id }
            keepAddingPlayers()   // the new host lets people in from now on
            refreshPlayers()
        default:
            break
        }
        onMessage?(message)
        onGameMessage?(message)
    }

    private func playerLeft(_ id: String) {
        lastSeen[id] = nil
        if id == hostID { hostID = nil }   // the host dropped without passing it on: the smallest id lets people in
        GroupVoice.shared.remove(id)
        others[id] = nil
        order.removeAll { $0 == id }
        refreshPlayers()
        // Everyone else left: this match is empty, so look for people again with the same
        // room (a match can't take new people once it is made). Whoever comes back finds me.
        if others.isEmpty, match != nil, let room = lastJoin {
            print("🎮 GameCenter: alone now, searching again")
            let wasHost = isHost
            join(code: room.code, game: room.game, isHost: wasHost || room.isHost, keepMic: true)
        }
    }

    private func refreshPlayers() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            players = [me] + order.compactMap { id in
                guard var p = others[id] else { return nil }
                p.isHost = (id == hostID)
                return p
            }
        }
        if players.count >= 2 { nobodyFound = false }
    }

    /// The same UUID on every phone for one Game Center player.
    static func stableID(_ gamePlayerID: String) -> UUID {
        let bytes = Array(SHA256.hash(data: Data(gamePlayerID.utf8)).prefix(16))
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    /// Same game + same code → same number. Taboo 10000+code, Diwaniya 20000+code.
    private static func group(code: String, game: GroupGame) -> Int {
        let digits = code.compactMap(\.wholeNumberValue).reduce(0) { $0 * 10 + $1 }
        return (game == .taboo ? 10_000 : 20_000) + digits
    }
}

// MARK: - GKMatchDelegate

extension GameCenterSession: GKMatchDelegate {

    nonisolated func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        let id = player.gamePlayerID
        if data.first == GroupVoice.packetTag {          // voice: play it now, off the main thread
            GroupVoice.shared.receive(data.dropFirst(), from: id)
            return
        }
        if data.first == Self.pingTag {                  // "I'm here" from that phone
            Task { @MainActor in self.heard(id) }
            return
        }
        guard let message = try? JSONDecoder().decode(GroupMessage.self, from: data) else {
            print("🎮 GameCenter: got a message this version can't read (other phone has a different build?)")
            return
        }
        print("🎮 GameCenter: got \(message)")
        Task { @MainActor in self.receive(message, from: id) }
    }

    nonisolated func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        let id = player.gamePlayerID
        Task { @MainActor in
            switch state {
            case .connected:
                self.status = .connected
                self.sayHello()          // the newcomer needs to know who I am
                self.restartAdding()     // start looking fresh (the old look may be stuck)
            case .disconnected:
                self.playerLeft(id)
                self.keepAddingPlayers()
            default:
                break
            }
        }
    }
}
