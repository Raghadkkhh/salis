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

    private var splash: some View {
        SalisSplashView(onFinish: {
            if !isFirstLaunch { closeSplash() }
        })
        .ignoresSafeArea()
        // Same button and position as «كمّل» on the next pages
        .overlay(alignment: .bottom) {
            if isFirstLaunch && showStartButton {
                BottomButton(title: L10n.Welcome.cta) {
                    closeSplash()
                }
                .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if !isFirstLaunch { closeSplash() }
        }
        .task {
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

private struct OnboardingFlow: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        ZStack {
            switch viewModel.step {
            case .prayer:
                PrayerView(viewModel: viewModel)
                    .transition(.opacity)
            case .beforeWeStart:
                BeforeWeStartView(viewModel: viewModel)
                    .transition(.opacity)
            case .goals:
                GoalsView(viewModel: viewModel)
                    .transition(.opacity)
            case .profile:
                ProfileSetupView(viewModel: viewModel)
                    .transition(.opacity)
            }
        }
    }
}

#Preview {
    ContentView().salisPreview()
}
