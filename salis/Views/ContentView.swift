//
//  ContentView.swift
//  salis
//
//  Root: splash → onboarding (first launch) → home. Every change is a fade.
//  Also holds the temporary home screen.
//

import SwiftUI

struct ContentView: View {
    @State private var appViewModel = AppViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.navy800
                .ignoresSafeArea()

            switch appViewModel.phase {
            case .splash:
                SplashView(startAt: appViewModel.splashStartsAt) {
                    appViewModel.skipSplash()
                }
                .transition(.opacity)

            case .onboarding:
                if let onboarding = appViewModel.onboarding {
                    OnboardingFlow(viewModel: onboarding)
                        .transition(.opacity)
                }

            case .home:
                HomeView(profile: appViewModel.profile) {
                    appViewModel.resetOnboarding()
                }
                .transition(.opacity)
            }
        }
        .task {
            await appViewModel.runSplash(reduceMotion: reduceMotion)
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

// MARK: - Temporary home

struct HomeView: View {
    let profile: UserProfile?
    let onReset: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(L10n.Home.title)
                        .font(AppFont.text(.title, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .accessibilityAddTraits(.isHeader)

                    if let goals = profile?.goals, !goals.isEmpty {
                        Text(L10n.Home.goals)
                            .font(AppFont.text(.headline))
                            .foregroundStyle(Color.yellow500)
                            .padding(.top, 8)

                        ForEach(goals) { goal in
                            HStack(spacing: 10) {
                                Text(verbatim: goal.position.arabicDigits)
                                    .font(AppFont.text(.footnote, .bold))
                                    .foregroundStyle(Color.navy800)
                                    .frame(width: 28, height: 28)
                                    .background(RoundedRectangle(cornerRadius: 7).fill(goal.badgeColor))
                                    .accessibilityHidden(true)
                                Text(goal.title)
                                    .font(AppFont.text(.body))
                                    .foregroundStyle(Color.textPrimary)
                            }
                        }
                    }

                    NavigationLink {
                        BirdGameView()
                    } label: {
                        Text(L10n.Home.birdTest)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 24)

                    Button(action: onReset) {
                        Text(L10n.Home.reset)
                            .font(AppFont.text(.body, .medium))
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color.indigo400, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background {
                WelcomeBackground()
            }
        }
    }
}

// MARK: - Previews

#Preview("App") {
    ContentView().salisPreview()
}

#Preview("Home") {
    HomeView(profile: UserProfile(goals: [.confidence, .professional], completedAt: Date()), onReset: {})
        .salisPreview()
}
