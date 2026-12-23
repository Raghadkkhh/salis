//
//  ContentView.swift
//  salis
//
//  First launch: splash + «يلا نبدأ» → onboarding → home.
//  Later launches: splash → home.
//

import SwiftUI

struct ContentView: View {
    @State private var appViewModel = AppViewModel()
    @State private var showSplash = true
    @State private var showStartButton = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// True until the user finishes onboarding once.
    private var isFirstLaunch: Bool { appViewModel.profile == nil }

    var body: some View {
        ZStack {
            Color.navy800
                .ignoresSafeArea()

            if showSplash {
                splash
                    .transition(.opacity)
            } else {
                switch appViewModel.phase {
                case .onboarding:
                    if let onboarding = appViewModel.onboarding {
                        OnboardingFlow(viewModel: onboarding)
                            .transition(.opacity)
                    }
                case .home:
                    HomeView()
                        .transition(.opacity)
                }
            }
        }
    }

    // MARK: - Splash

    private var splash: some View {
        SalisSplashView(onFinish: {
            // Returning users go straight to home. New users tap the button.
            if !isFirstLaunch { closeSplash() }
        })
        .overlay(alignment: .bottom) {
            if isFirstLaunch && showStartButton {
                Button {
                    appViewModel.onboarding?.startTapped()
                    closeSplash()
                } label: {
                    Text(L10n.Welcome.cta)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .task {
            // The button appears once the splash text is showing.
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.5 : 4.5))
            withAnimation(.easeOut(duration: 0.4)) {
                showStartButton = true
            }
        }
    }

    private func closeSplash() {
        withAnimation(.easeInOut(duration: 0.4)) {
            showSplash = false
        }
    }
}

/// Shows the current onboarding screen.
private struct OnboardingFlow: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        ZStack {
            switch viewModel.step {
            case .welcome:
                WelcomeView(viewModel: viewModel)
                    .transition(.opacity)
            case .prayer:
                PrayerView(viewModel: viewModel)
                    .transition(.opacity)
            case .beforeWeStart:
                BeforeWeStartView(viewModel: viewModel)
                    .transition(.opacity)
            case .goals:
                GoalsView(viewModel: viewModel)
                    .transition(.opacity)
            }
        }
    }
}

#Preview {
    ContentView().salisPreview()
}
