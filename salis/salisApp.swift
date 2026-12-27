import SwiftUI

@main
struct salisApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                          .preferredColorScheme(.dark)
                          .environment(\.layoutDirection, .rightToLeft)
                          .environment(\.locale, Locale(identifier: "ar"))
        }
    }
}
