//
//  DiwaniyaExitAlert.swift
//  salis
//
//  DiwaniyaExitAlert (11-C): the shared exit dialog (GroupExitDialog) with the Diwaniya wording.
//

import SwiftUI

struct DiwaniyaExitAlert: View {
    let onStay: () -> Void
    let onLeave: () -> Void

    var body: some View {
        GroupExitDialog(
            title: "تبغى تطلع من الديوانية؟",
            message: "تقدر ترجع لها أي وقت،\nوالباقين يكملون سوالفهم.",
            stayTitle: "كمّل",
            onStay: onStay,
            onLeave: onLeave
        )
    }
}

#Preview("DiwaniyaExitAlert") {
    ZStack {
        GroupBackground()
        DiwaniyaExitAlert(onStay: {}, onLeave: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
