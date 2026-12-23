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

    private enum Step {
        case entry
        case lobby(code: String?, isHost: Bool)
        case playing
    }

    @State private var step: Step = .entry

    var body: some View {
        ZStack {
            switch step {
            case .entry:
                RoomEntryView(
                    game: .taboo,
                    onBack: onClose,
                    onCreate: { go(.lobby(code: nil, isHost: true)) },          // new room, new code
                    onJoin: { code in go(.lobby(code: code, isHost: false)) }   // same lobby, their code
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
                        LobbyPlayer(name: "نورة", isMe: false, isReady: false, avatar: .girlHijab)
                    ],
                    onBack: { go(.entry) },
                    onStart: { go(.playing) }
                )
                .transition(.opacity)

            case .playing:
                // 10-B when it is my turn, 10-C when it is someone else's
                TabooGameView(
                    onExit: { go(.entry) }   // Later: go to 10-E (TabooResultView)
                )
                .transition(.opacity)
            }
        }
    }

    private func go(_ next: Step) {
        withAnimation(.easeInOut(duration: 0.3)) { step = next }
    }
}

#Preview {
    TabooFlowView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
