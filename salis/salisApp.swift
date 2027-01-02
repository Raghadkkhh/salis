import SwiftUI

@main
struct salisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .iPadColumn()                  // iPad: a phone-width column in the middle
                .preferredColorScheme(.dark)   // the app is dark only (mentor: no light mode)
                .environment(\.layoutDirection, AppLanguage.layoutDirection)
                .environment(\.locale, AppLanguage.locale)
                .task { await CloudContent.load() }
                .task { GameCenterSession.shared.authenticate() }   // sign in for the group games
        }
    }
}
