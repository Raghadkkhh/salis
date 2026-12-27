//
//  HomeView.swift
//  salis
//
//  الصفحة الرئيسية (5-A → 5-D): تجمع كل القطع وتربطها بـ HomeViewModel وتمسك التنقل.
//  الترتيب من فوق لتحت: الشريط العلوي ← التقدم الأسبوعي ← العنوان ← الكاروسيل ← معلومات اللعبة.
//

import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            ScrollView {
                content
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .background { HomeBackground() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                destination(for: route)
            }
        }
        .sheet(isPresented: $viewModel.isAboutPresented) {
            AboutSheetView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(SalisRadius.sheet)
        }
        // الألعاب الفردية (العصفور والسيارة) ملء الشاشة
        .fullScreenCover(
            isPresented: Binding(
                get: { viewModel.soloGame != nil },
                set: { if !$0 { viewModel.soloGame = nil } }
            ),
            onDismiss: { viewModel.refreshWeek() }
        ) {
            soloGameView
                .preferredColorScheme(.dark)
        }
        // نحدّث الأيام لما يرجع للتطبيق (ممكن صار يوم جديد)…
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.refreshWeek() }
        }
        // …ولما يرجع للهوم من لعبة (عشان يتحول اليوم أصفر)
        .onChange(of: viewModel.path) { _, path in
            if path.isEmpty { viewModel.refreshWeek() }
        }
        .environment(\.layoutDirection, .rightToLeft)
        
    }

    // MARK: - المحتوى

    private var content: some View {
        VStack(spacing: 0) {
            HomeTopBar(
                onAvatarTap: { viewModel.avatarTapped() },
                onInfoTap: { viewModel.infoTapped() }
            )

            WeeklyProgressCard(week: viewModel.week)
                .padding(.top, SalisSpacing.lg)

            Text("جاهز نتمرن اليوم؟", comment: "عنوان الصفحة الرئيسية")
                .font(SalisFont.title1)
                .foregroundStyle(SalisColors.indigo50)
                .multilineTextAlignment(.center)
                .padding(.horizontal, SalisSpacing.screenMargin)
                .padding(.top, SalisSpacing.xxl)
                .accessibilityAddTraits(.isHeader)

            GameCarousel(viewModel: viewModel)
                .padding(.top, SalisSpacing.xl)

            GameInfoView(game: viewModel.selectedGame)
                .padding(.top, SalisSpacing.sm)
                .animation(.easeInOut(duration: 0.2), value: viewModel.selectedIndex)
                .padding(.bottom, SalisSpacing.xxl)
        }
    }

    // MARK: - الألعاب الفردية

    @ViewBuilder
    private var soloGameView: some View {
        if viewModel.soloGame == .plane {
            // لعبة العصفور (جمانة) — زر الرجوع فيها يسكّرها (dismiss)
            MountainGameView()
        } else if viewModel.soloGame == .road {
            // طريق الجُمل (رغد)
            CarGameFlow(onClose: { viewModel.soloGame = nil })
                .environment(\.layoutDirection, .rightToLeft)
        }
    }

    // MARK: - التنقل (شاشات مؤقتة لين تجهز)

    @ViewBuilder
    private func destination(for route: HomeRoute) -> some View {
        switch route {
        case .gameIntro(let kind):
            // قول بس لا تقول (لمياء) — تفتح اللعبة، و✕/رجوع يرجع للرئيسية
            if kind == .taboo {
                TabooFlowView(onClose: { viewModel.path.removeAll() })
                    .toolbar(.hidden, for: .navigationBar)
            } else if kind == .fire {
                // ديوانية سلس (لمياء)
                DiwaniyaFlowView(onClose: { viewModel.path.removeAll() })
                    .toolbar(.hidden, for: .navigationBar)
            } else {
                let game = viewModel.games.first { $0.kind == kind }
                PlaceholderScreen(title: Text(game?.title ?? "اللعبة"))
            }
        case .profile:
            ProfileView()
        }
    }
}

// MARK: - شاشة مؤقتة

/// تُستخدم لين تجهز الشاشات الحقيقية (مقدمة اللعبة)
private struct PlaceholderScreen: View {
    let title: Text

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            title
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
            Text("قريبًا", comment: "نص مؤقت في شاشة لسا ما انبنت")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo200)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SalisColors.navy800)
    }
}

// MARK: - Preview

#Preview {
    HomeView()
}
