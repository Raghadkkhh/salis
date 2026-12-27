//
//  TabooFlowView.swift
//  salis
//
//  Connects the screens of "قول بس لا تقول":
//  10-0 RoomEntry → 10-A Lobby → 10-B / 10-C game → 10-E result.
//  Open this one view to start the game.
//

import SwiftUI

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

    var body: some View {
        ZStack {
            switch step {
            case .entry:
                RoomEntryView(
                    game: .taboo,
                    onBack: onClose,
                    onCreate: {                                   // new room, new code
                        roomCode = RoomCode.make(); isHost = true
                        go(.lobby(code: roomCode, isHost: true))
                    },
                    onJoin: { code in                             // same lobby, their code
                        roomCode = code; isHost = false
                        go(.lobby(code: code, isHost: false))
                    }
                )
                .transition(.opacity)

            case .lobby(let code, let isHost):
                TabooLobbyView(
                    roomCode: code,
                    isHost: isHost,
                    // Sample players: the host is ريم. When I join, I am سلطان.
                    players: [
                        LobbyPlayer(name: "ريم", isMe: isHost, isReady: true, avatar: .girlLongHair),
                        LobbyPlayer(name: "سلطان", isMe: !isHost, isReady: true, avatar: .boyShemagh),
                        LobbyPlayer(name: "نورة", isMe: false, isReady: true, avatar: .girlHijab)
                    ],
                    onBack: { go(.entry) },
                    onStart: { go(.playing) }
                )
                // On entering a room (made or joined), the first time only:
                // "الشروط والأحكام" (mentor: real people talk here)
                .groupRulesGate(key: GroupRules.tabooKey)
                .transition(.opacity)

            case .playing:
                // 10-B when it is my turn, 10-C when it is someone else's
                TabooGameView(
                    totalSeconds: turnSeconds,
                    onFinish: { result in
                        DailyActivity.recordPractice()   // today counts in the week and the streak
                        go(.result(result))
                    }
                )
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
        // Every button in the game gives a light tap (haptics team rule).
        // Choices (ratings, who goes next) use .plain + their own .selection instead.
        .buttonStyle(GroupTapStyle())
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
