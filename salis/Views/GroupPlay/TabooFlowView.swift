//
//  TabooFlowView.swift
//  salis
//
//  Connects the screens of "قول بس لا تقول":
//  10-0 RoomEntry → 10-A Lobby → 10-B / 10-C game → 10-E result.
//  Open this one view to start the game.
//

import SwiftUI

/// A one-button notice shown over the group game.
struct GroupNotice: Equatable {
    var icon: String
    var title: String
    var message: String
}

struct TabooFlowView: View {

    /// Called when the player leaves the game from the first screen.
    var onClose: () -> Void = {}
    /// Seconds for each turn: 180 in the app, shorter to test.
    var turnSeconds: Int = 180

    private enum Step {
        case entry
        case lobby(code: String?, isHost: Bool)
        case playing
        case result(TabooSessionResult)
    }

    @State private var step: Step = .entry
    /// The room we are in, kept so "العب مرة ثانية" goes back to the same room and friends.
    @State private var roomCode = ""
    @State private var isHost = true
    /// Game Center room (real players). See GameCenterSession.
    @State private var session = GameCenterSession.shared
    /// Host pressed back in the lobby: ask "leave only" or "close for everyone".
    @State private var showLobbyExit = false
    /// Online: who explains first (the host picks and tells everyone).
    @State private var firstExplainer: UUID?
    /// A notice in the game's style: the host closed the room, or the host changed.
    @State private var notice: GroupNotice?
    /// With Game Center the host can change (the old one left), so ask the session.
    private var amHost: Bool { session.isSignedIn ? session.isHost : isHost }

    var body: some View {
        ZStack {
            switch step {
            case .entry:
                RoomEntryView(
                    game: .taboo,
                    onBack: onClose,
                    onCreate: {                                   // new room, new code
                        roomCode = RoomCode.make(); isHost = true
                        if session.isSignedIn { RoomRegistry.open(code: roomCode) }   // so others can find it
                        go(.lobby(code: roomCode, isHost: true))
                    },
                    onJoin: { code in                             // same lobby, their code
                        roomCode = code; isHost = false
                        go(.lobby(code: code, isHost: false))
                    },
                    // Real rooms: a wrong code says so right away instead of waiting in the lobby
                    checkRoom: session.isSignedIn ? { code in await RoomRegistry.exists(code: code) } : nil
                )
                .transition(.opacity)

            case .lobby(let code, let isHost):
                TabooLobbyView(
                    roomCode: code,
                    isHost: session.isSignedIn ? session.isHost : isHost,
                    // Game Center: the real people in this room. Without it: sample players
                    // (the host is ريم; when I join, I am سلطان).
                    players: session.isSignedIn ? session.players : [
                        LobbyPlayer(name: "ريم", isMe: isHost, isReady: true, avatar: .girlLongHair, isHost: true),
                        LobbyPlayer(name: "سلطان", isMe: !isHost, isReady: true, avatar: .boyShemagh),
                        LobbyPlayer(name: "نورة", isMe: false, isReady: true, avatar: .girlHijab)
                    ],
                    maxPlayers: GameCenterSession.maxPlayers,
                    samplesJoin: !session.isSignedIn,
                    onBack: {
                        // Host with people in the room: choose. Everyone else just leaves.
                        if session.isSignedIn, amHost, session.players.count > 1 {
                            withAnimation(.easeOut(duration: 0.2)) { showLobbyExit = true }
                        } else {
                            if session.isSignedIn, amHost { RoomRegistry.close(code: roomCode) }   // left it empty
                            session.leaveRoom()
                            go(.entry)
                        }
                    },
                    onStart: {
                        if session.isSignedIn {
                            firstExplainer = session.startGame()   // tells every phone to start
                        }
                        go(.playing)
                    }
                )
                .onAppear {
                    if let code { session.join(code: code, game: .taboo, isHost: isHost) }
                }
                // Signed in after the room opened: join now
                .onChange(of: session.isSignedIn) { _, signedIn in
                    if signedIn, let code { session.join(code: code, game: .taboo, isHost: isHost) }
                }
                // Joined by a number and nobody came in 20 seconds: ask, don't just wait
                .overlay {
                    if session.nobodyFound, !amHost, !showLobbyExit {
                        GroupExitDialog(
                            title: "ما لقينا أحد بهالرقم",
                            message: "تأكد من الرقم مع صاحب الغرفة، أو انتظر شوي.",
                            stayTitle: "أدخل الرقم مرة ثانية",
                            leaveTitle: "أنتظر شوي",
                            systemImage: "number",
                            onStay: {
                                session.leaveRoom()
                                go(.entry)
                            },
                            onLeave: { withAnimation(.easeOut(duration: 0.2)) { session.keepWaiting() } }
                        )
                        .transition(.opacity)
                    }
                }
                .overlay {
                    if showLobbyExit {
                        GroupExitDialog(
                            title: "تبي تطلع من الغرفة؟",
                            message: "أنت اللي سويت الغرفة: تقدر تطلع بس، أو تقفلها للكل.",
                            stayTitle: "كمّل",
                            onStay: { withAnimation(.easeOut(duration: 0.2)) { showLobbyExit = false } },
                            onLeave: {
                                showLobbyExit = false
                                session.leaveRoom()          // the next person becomes the host
                                go(.entry)
                            }
                        )
                        .environment(\.closeRoomForAll, {
                            showLobbyExit = false
                            RoomRegistry.close(code: roomCode)
                            session.closeRoomForAll()
                            go(.entry)
                        })
                        .transition(.opacity)
                    }
                }
                // On entering a room (made or joined), the first time only:
                // "الشروط والأحكام" (mentor: real people talk here)
                .groupRulesGate(key: GroupRules.tabooKey)
                .transition(.opacity)

            case .playing:
                // 10-B when it is my turn, 10-C when it is someone else's
                TabooGameView(
                    players: session.isSignedIn ? session.players : TabooGameView.samplePlayers(me: 0),
                    totalSeconds: turnSeconds,
                    online: session.isSignedIn,
                    firstExplainer: firstExplainer,
                    onFinish: { result in
                        DailyActivity.recordPractice()   // today counts in the week and the streak
                        session.leaveRoom()
                        go(.result(result))
                    }
                )
                .environment(\.closeRoomForAll, (session.isSignedIn && amHost) ? {
                    RoomRegistry.close(code: roomCode)
                    session.closeRoomForAll()
                    go(.entry)
                } : nil)
                .transition(.opacity)

            case .result(let result):
                TabooResultView(
                    result: result,
                    onClose: onClose,                       // ✕ → home
                    onSave: { benefit, confidence in          // احفظ وكمّل: save for رحلتي, then home
                        GroupSessionStore.save(game: .taboo, result: result,
                                               benefit: benefit, confidence: confidence)
                        onClose()
                    },
                    onPlayAgain: { go(.lobby(code: roomCode, isHost: isHost)) }   // same room, same friends
                )
                .transition(.opacity)
            }
        }
        // Weak connection: a note at the top until it's back (every screen of the game)
        .overlay(alignment: .top) {
            WeakConnectionBanner()
                .padding(.top, 64)
                .animation(.easeInOut(duration: 0.3), value: session.connectionWeak)
                .animation(.easeInOut(duration: 0.3), value: session.weakIDs)
        }
        // Every button in the game gives a light tap (haptics team rule).
        // Choices (ratings, who goes next) use .plain + their own .selection instead.
        .buttonStyle(GroupTapStyle())
        .onAppear {
            session.onMessage = { message in
                switch message {
                case .start(let first): // the host pressed "انطلق" on their phone
                    if case .lobby = step {
                        firstExplainer = first
                        go(.playing)
                    }
                case .roomClosed:       // the host closed the room for everyone
                    session.leave()
                    go(.entry)
                    show(GroupNotice(icon: "door.left.hand.closed",
                                     title: "المضيف قفل الغرفة",
                                     message: "تقدر تسوي غرفة جديدة أو تدخل غرفة ثانية."))
                case .newHost(_, let name, let leaver):   // the host left, the room stays
                    if session.isHost {
                        show(GroupNotice(icon: "crown",
                                         title: "صرت المضيف",
                                         message: "ما عاد \(leaver) في الغرفة، وصار القرار لك: تبدأ اللعبة أو تقفل الغرفة."))
                    } else {
                        show(GroupNotice(icon: "crown",
                                         title: "تغيّر المضيف",
                                         message: "ما عاد \(leaver) في الغرفة، والمضيف الحين \(name)."))
                    }
                default:
                    break
                }
            }
        }
        .onDisappear { session.leaveRoom() }
        // Same look as the game's other dialogs (not the system alert)
        .overlay {
            if let notice {
                GroupNoticeDialog(
                    systemImage: notice.icon,
                    title: notice.title,
                    message: notice.message,
                    onDone: { withAnimation(.easeOut(duration: 0.2)) { self.notice = nil } }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .sensoryFeedback(.warning, trigger: notice) { _, new in new != nil }
    }

    private func show(_ newNotice: GroupNotice) {
        withAnimation(.easeOut(duration: 0.2)) { notice = newNotice }
    }

    private func go(_ next: Step) {
        withAnimation(.easeInOut(duration: 0.3)) { step = next }
    }
}

#Preview("تجربة: ١٥ ثانية لكل دور") {
    // Previews forget the agreement, so the terms popup shows every time
    let _ = UserDefaults.standard.removeObject(forKey: GroupRules.tabooKey)
    TabooFlowPreviewHost()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}

/// Preview only: stands in for the home screen, so back / save / ✕ show where they go.
private struct TabooFlowPreviewHost: View {
    @State private var isOpen = true

    var body: some View {
        if isOpen {
            TabooFlowView(onClose: { isOpen = false }, turnSeconds: 15)
        } else {
            VStack(spacing: 16) {
                Text("هنا الشاشة الرئيسية (حق مها)")
                Button("افتح اللعبة مرة ثانية") { isOpen = true }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(GroupTheme.background.ignoresSafeArea())
        }
    }
}
