//
//  ProfileView.swift
//  salis
//
//  صفحة «حسابي» (7-A): تجمع القطع وتربطها بـ ProfileViewModel.
//  الترتيب: الشريط العلوي ← الأفاتار والاسم ← «رحلتي» ← النجوم ← السلسلة ← الشارات ← التواصل.
//  وفوقها نافذة «اختر شخصيتك» (7-B) أو «عدّل اسمك» (7-C) لما تنفتح.
//

import SwiftUI

struct ProfileView: View {
    @State private var viewModel: ProfileViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: ProfileViewModel = ProfileViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            ProfileBackground()

            // الشريط فوق والسكرول تحته (مو فوق بعض): كذا المحتوى يختفي عند عنوان البوكس اللاصق
            // وما يطلع فوقه تحت كلمة «حسابي»
            VStack(spacing: 0) {
                ProfileTopBar { dismiss() }
                ScrollView {
                    content
                }
                .scrollIndicators(.hidden)
            }
            // الصفحة ما تتحرك مع الكيبورد (بس نافذة الاسم ترتفع)
            .ignoresSafeArea(.keyboard)
            // لما تنفتح نافذة: الصفحة وراها تتغبّش وما تنضغط
            .blur(radius: isOverlayShown ? 10 : 0)
            .allowsHitTesting(!isOverlayShown)
            .accessibilityHidden(isOverlayShown)

            if viewModel.isAvatarPickerPresented {
                AvatarPickerOverlay(
                    selected: viewModel.avatar,
                    onSelect: { viewModel.select($0) },
                    onClose: { setPicker(visible: false) }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.95)))
                .zIndex(1)
            }

            if viewModel.isRenamePresented {
                RenameOverlay(
                    name: $viewModel.draftName,
                    canSave: viewModel.canSaveName,
                    onSave: { setRename(visible: false, save: true) },
                    onClose: { setRename(visible: false) }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.95)))
                .zIndex(2)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { viewModel.refresh() }
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
    }

    // MARK: - المحتوى

    private var content: some View {
        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
            ProfileHeader(
                avatar: viewModel.avatar,
                name: viewModel.name,
                onEditAvatar: { setPicker(visible: true) },
                onEditName: { setRename(visible: true) }
            )

            journeyTitle
                .padding(.top, SalisSpacing.xl)
                .padding(.bottom, SalisSpacing.md)

            StarsSection(progress: viewModel.progress)
            sectionGap
            StreakSection(progress: viewModel.progress, today: viewModel.todayIndex, streak: viewModel.streak)
            sectionGap
            BadgesSection(progress: viewModel.progress)
            sectionGap
            SocialSection(sessionsCount: viewModel.progress.groupSessionsCount)
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .padding(.bottom, SalisSpacing.xxxl)
    }

    private var journeyTitle: some View {
        VStack(alignment: .leading, spacing: SalisSpacing.xxs) {
            Text("رحلتي", comment: "عنوان قسم التقدم في صفحة الحساب")
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
                .accessibilityAddTraits(.isHeader)
            Text("تدريبك واستمرارك، مو قياس للطلاقة.", comment: "وصف تحت عنوان رحلتي")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo200)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sectionGap: some View {
        Color.clear.frame(height: SalisSpacing.md)
    }

    private var isOverlayShown: Bool {
        viewModel.isAvatarPickerPresented || viewModel.isRenamePresented
    }

    private func setRename(visible: Bool, save: Bool = false) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.35)) {
            if visible {
                viewModel.startRenaming()
            } else if save {
                viewModel.saveName()
            } else {
                viewModel.cancelRenaming()
            }
        }
    }

    private func setPicker(visible: Bool) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.35)) {
            visible ? viewModel.showAvatarPicker() : viewModel.hideAvatarPicker()
        }
    }
}

// MARK: - Previews

#Preview("7-A · حسابي (فاضي)") {
    NavigationStack {
        ProfileView()
    }
}

#Preview("7-A · حسابي (بيانات تجريبية)") {
    NavigationStack {
        ProfileView(viewModel: ProfileViewModel(progressSource: SampleProfileProgress()))
    }
}

#Preview("7-B · اختر شخصيتك") {
    let viewModel = ProfileViewModel()
    viewModel.isAvatarPickerPresented = true
    return NavigationStack {
        ProfileView(viewModel: viewModel)
    }
}

#Preview("7-C · عدّل اسمك") {
    let viewModel = ProfileViewModel()
    viewModel.startRenaming()
    return NavigationStack {
        ProfileView(viewModel: viewModel)
    }
}
