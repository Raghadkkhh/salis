//
//  DiwaniyaResultView.swift
//  salis
//
//  DiwaniyaResult (11-D): the shared result screen (TabooResultView) with the Diwaniya wording:
//  "كم مرة تكلمت" and "ارجع للديوانية", no rounds.
//

import SwiftUI

struct DiwaniyaResultView: View {
    var players: [LobbyPlayer] = DiwaniyaRoomView.samplePlayers()
    var result = TabooSessionResult(minutes: 18, wordsIGuessed: 7, rounds: 1)
    var onClose: () -> Void = {}
    var onSave: (_ benefit: Int, _ confidence: Int) -> Void = { _, _ in }
    var onBackToRoom: () -> Void = {}

    var body: some View {
        TabooResultView(
            players: players,
            result: result,
            onClose: onClose,
            onSave: onSave,
            onPlayAgain: onBackToRoom,
            gameTitle: "ديوانية سلس",
            showsRounds: false,
            countTitle: "كم مرة تكلمت",
            secondaryTitle: "ارجع للديوانية"
        )
    }
}

#Preview("DiwaniyaResult") {
    DiwaniyaResultView()
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
