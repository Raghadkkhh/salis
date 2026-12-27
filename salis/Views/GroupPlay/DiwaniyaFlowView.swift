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
    @State private var players = DiwaniyaRoomView.samplePlayers()

    var body: some View {
        ZStack {
            switch step {
            case .room:
                DiwaniyaRoomView(players: players) { result in
                    DailyActivity.recordPractice()   // today counts in the week and the streak
                    go(.result(result))
                }
                .transition(.opacity)

            case .result(let result):
                DiwaniyaResultView(
                    players: players,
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
