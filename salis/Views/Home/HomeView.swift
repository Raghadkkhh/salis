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
            // Haptics: swiping to another game = selection
            .sensoryFeedback(.selection, trigger: viewModel.selectedIndex)
            .background { HomeBackground() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                destination(for: route)
            }
        }
        // Haptics (team rule): every button = a light tap
        .buttonStyle(GroupTapStyle())
        .sheet(isPresented: $viewModel.isAboutPresented) {
            AboutSheetView()
                .buttonStyle(GroupTapStyle())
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
                .iPadColumn()                  // full screen covers aren't inside the root column
                .preferredColorScheme(.dark)
                .buttonStyle(GroupTapStyle())   // light tap on every button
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

// MARK: - الشريط العلوي: الأفاتار وزر المعلومات

struct HomeTopBar: View {
    var onAvatarTap: () -> Void = {}
    var onInfoTap: () -> Void = {}

    /// الأفاتار المختار (مشترك مع «حسابي» وشاشات لمياء) — يتحدث على طول لما يتغير
    @AppStorage(PlayerStorageKey.avatar) private var selectedAvatar = Avatar.fallback.rawValue

    /// مقاس الأفاتار في التصميم = 44 (نفس أقل مساحة لمس)
    private let avatarSize = SalisSize.minTouchTarget

    var body: some View {
        // في RTL أول عنصر يطلع على اليمين
        HStack {
            avatarButton
            Spacer()
            infoButton
        }
        .frame(height: SalisSize.minTouchTarget)
        .padding(.horizontal, SalisSpacing.screenMargin)
    }

    // MARK: - الأفاتار → الملف الشخصي

    private var avatarButton: some View {
        Button {
            onAvatarTap()
        } label: {
            PlayerAvatar(avatar: Avatar(storedValue: selectedAvatar), size: avatarSize)
                .overlay(
                    Circle().strokeBorder(SalisColors.yellow500, lineWidth: SalisBorder.selected)
                )
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityLabel(Text("الملف الشخصي", comment: "زر الأفاتار في الهوم — يفتح الملف الشخصي"))
    }

    // MARK: - زر المعلومات → عن سلس

    private var infoButton: some View {
        Button {
            onInfoTap()
        } label: {
            // حرف «i» رفيع وصغير مثل التصميم (أيقونة SF «info» كانت كبيرة وفيها زوائد)
            Text(verbatim: "i")
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(SalisColors.indigo50)
                .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                // الستايل قايد: خلفية زر الأيقونة فاتحة بشفافية ١٠٪، بدون حد ولا ظل
                .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                // الدائرة 40 بس مساحة اللمس 44
                .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                .contentShape(Circle())
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityLabel(Text("عن سلس", comment: "زر المعلومات في الهوم — يفتح شيت عن سلس"))
    }
}

// MARK: - كرت التقدّم الأسبوعي

struct WeeklyProgressCard: View {
    let week: [DayProgress]

    /// مقاس دائرة اليوم في التصميم
    private let circleSize: CGFloat = 32

    var body: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.sm) {
            Text("مستوى التقدّم الأسبوعي", comment: "عنوان كرت التقدم الأسبوعي في الهوم")
                .font(SalisFont.secondary.weight(.semibold))
                .foregroundStyle(SalisColors.indigo200)
                .accessibilityAddTraits(.isHeader)

            // الأيام موزعة على كامل العرض (space-between). في RTL الأحد يطلع يمين
            HStack(spacing: 0) {
                ForEach(Array(week.enumerated()), id: \.element.id) { index, day in
                    dayView(day)
                    if index < week.count - 1 {
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(.vertical, SalisSpacing.md)
        .padding(.horizontal, SalisSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SalisColors.navy800, in: RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SalisRadius.card, style: .continuous)
                .strokeBorder(SalisColors.glowTop, lineWidth: SalisBorder.regular)
        )
        .padding(.horizontal, SalisSpacing.screenMargin)
    }

    // MARK: - يوم واحد

    private func dayView(_ day: DayProgress) -> some View {
        VStack(spacing: SalisSpacing.xxs) {
            dayCircle(day.status)
            Text(day.day.letter)
                .font(SalisFont.caption.weight(.semibold))
                .foregroundStyle(day.status == .today ? SalisColors.indigo50 : SalisColors.indigo200)
        }
        // VoiceOver يقرأ اليوم كامل: «الخميس، اليوم»
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("\(String(localized: day.day.name))، \(String(localized: day.status.accessibilityLabel))",
                 comment: "قراءة VoiceOver ليوم في التقدم الأسبوعي: اسم اليوم، الحالة")
        )
    }

    @ViewBuilder
    private func dayCircle(_ status: DayStatus) -> some View {
        switch status {
        case .done:
            // تم: أصفر وفيه ✓ كحلي
            Circle()
                .fill(SalisColors.yellow500)
                .frame(width: circleSize, height: circleSize)
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(SalisColors.navy800)
                )

        case .today:
            // اليوم: حلقة برتقالية وتعبئة برتقالية خفيفة ١٤٪
            Circle()
                .fill(SalisColors.coral500.opacity(0.14))
                .frame(width: circleSize, height: circleSize)
                .overlay(
                    Circle().strokeBorder(SalisColors.coral500, lineWidth: SalisBorder.selected)
                )

        case .notStarted:
            // ما بدأ: دائرة فاضية
            Circle()
                .fill(SalisColors.glowTop)
                .frame(width: circleSize, height: circleSize)
        }
    }
}

// MARK: - Preview

#Preview {
    HomeView()
}
