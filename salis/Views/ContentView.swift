//
//  ContentView.swift
//  salis
//
//  Created by Raghad Alsnaie on 20/12/2026.
//

import SwiftUI

/// الشاشة الأساسية للتطبيق: تعرض شاشة البداية أول، ولما يخلص الانميشن تنتقل للرئيسية تلقائياً
struct ContentView: View {
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SalisSplashView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
                .transition(.opacity)
            } else {
                HomeView()
                    .transition(.opacity)
            }
        }
    }
}

#Preview {
    ContentView()
}
