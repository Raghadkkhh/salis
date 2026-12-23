import SwiftUI

@main
struct salisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.layoutDirection, AppLanguage.layoutDirection)
                .environment(\.locale, AppLanguage.locale)
                .preferredColorScheme(.dark)
        }
    }
}
