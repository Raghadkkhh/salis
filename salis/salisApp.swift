//
//  salisApp.swift
//  salis
//
//  Created by Raghad Alsnaie on 20/12/2026.
//

import SwiftUI

@main
struct salisApp: App {
    /// أول ما يفتح التطبيق تطلع شاشة البداية، ولما يضغط «يلا نبدأ» نروح للتطبيق
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            if showSplash {
                SalisSplashView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
                .transition(.opacity)
            } else {
                CarGameFlow()  
                    .transition(.opacity)
            }
        }
    }
}
