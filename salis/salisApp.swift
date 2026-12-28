import SwiftUI

@main
struct salisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)   // the app is dark only (mentor: no light mode)
                .environment(\.layoutDirection, AppLanguage.layoutDirection)
                .environment(\.locale, AppLanguage.locale)
                .task { await CloudContent.load() }
                .task { GameCenterSession.shared.authenticate() }   // sign in for the group games
        }
    }
}
