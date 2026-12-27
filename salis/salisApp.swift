import SwiftUI

@main
struct salisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)   // the app is dark only (mentor: no light mode)
                .environment(\.layoutDirection, AppLanguage.layoutDirection)
                .environment(\.locale, AppLanguage.locale)
        }
    }
}
