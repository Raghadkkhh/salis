//
//  DiwaniyaFlowView.swift
//  salis
//
//  Joins the Diwaniya screens together:
//  DiwaniyaRoom (11-A, with DiwaniyaTopic 11-B) → DiwaniyaExitAlert (11-C) → DiwaniyaResult (11-D).
//  Random group: no room code, you go straight into the room.
//  Home opens it; onClose goes back home.
//

import SwiftUI

struct DiwaniyaFlowView: View {

    var onClose: () -> Void = {}

    private enum Step: Equatable {
        case room
        case result(TabooSessionResult)
    }

    @State private var step: Step = .room
    @State private var samplePlayers = DiwaniyaRoomView.samplePlayers()
    /// Game Center: everyone who opened the Diwaniya joins one random group.
    @State private var session = GameCenterSession.shared
    private var players: [LobbyPlayer] { session.isSignedIn ? session.players : samplePlayers }
    /// Who was in the room when I left, for the result screen (the room list empties on leave).
    @State private var resultPlayers: [LobbyPlayer] = []

    var body: some View {
        ZStack {
            switch step {
            case .room:
                DiwaniyaRoomView(players: players, online: session.isSignedIn) { result in
                    DailyActivity.recordPractice()   // today counts in the week and the streak
                    resultPlayers = players
                    session.leaveRoom()
                    go(.result(result))
                }
                .onAppear { joinRoom() }
                .onChange(of: session.isSignedIn) { _, signedIn in if signedIn { joinRoom() } }
                .transition(.opacity)

            case .result(let result):
                DiwaniyaResultView(
                    players: resultPlayers,
                    result: result,
                    onClose: onClose,                       // ✕ → home
                    onSave: { benefit, confidence in          // احفظ وكمّل: save for رحلتي, then home
                        GroupSessionStore.save(game: .diwaniya, result: result,
                                               benefit: benefit, confidence: confidence)
                        onClose()
                    },
                    onBackToRoom: { go(.room) }             // ارجع للديوانية
                )
                .transition(.opacity)
            }
        }
        // Every button gives a light tap (haptics team rule)
        .buttonStyle(GroupTapStyle())
        // First time in this game: "الشروط والأحكام" (mentor: real people talk here)
        .groupRulesGate(key: GroupRules.diwaniyaKey)
        .onDisappear { session.leaveRoom() }
    }

    /// Random group: no code, everyone in the Diwaniya meets in the same group.
    private func joinRoom() {
        guard session.isSignedIn, session.status == .idle else { return }
        session.join(code: "0", game: .diwaniya, isHost: false)
    }

    private func go(_ next: Step) {
        withAnimation(.easeInOut(duration: 0.3)) { step = next }
    }
}

#Preview("ديوانية سلس") {
    // Previews forget the agreement, so the terms popup shows every time
    let _ = UserDefaults.standard.removeObject(forKey: GroupRules.diwaniyaKey)
    DiwaniyaFlowView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
