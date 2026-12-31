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

    @State private var savedGoals = ProfileGoals.load()
    @State private var goalsEditor: OnboardingViewModel?

    init(viewModel: ProfileViewModel = ProfileViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            ProfileBackground()

            VStack(spacing: 0) {
                ProfileTopBar { dismiss() }
                ScrollView {
                    content
                }
                .scrollIndicators(.hidden)
            }
            .ignoresSafeArea(.keyboard)
            .blur(radius: isOverlayShown ? 10 : 0)
            .allowsHitTesting(!isOverlayShown)
            .accessibilityHidden(isOverlayShown)

            if viewModel.isAvatarPickerPresented {
                AvatarPickerOverlay(
                    selected: viewModel.avatar,
                    onSelect: {
                        viewModel.select($0)
                        setPicker(visible: false)
                    },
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
        .onAppear {
            viewModel.refresh()
            savedGoals = ProfileGoals.load()
        }
        .environment(\.layoutDirection, .rightToLeft)
        .fullScreenCover(item: $goalsEditor, onDismiss: { savedGoals = ProfileGoals.load() }) { editor in
            GoalsView(viewModel: editor)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.dark)
        }

    }

    private var content: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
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
            SocialSection(sessionsCount: viewModel.progress.groupSessionsCount,
                          averageBenefit: viewModel.progress.groupAverageBenefit,
                          averageConfidence: viewModel.progress.groupAverageConfidence)
            sectionGap
            MyGoalsSection(saved: savedGoals, onEdit: startEditingGoals)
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

    private func startEditingGoals() {
        let editor = OnboardingViewModel(onFinish: { _ in goalsEditor = nil })
        editor.loadForEditing(goals: savedGoals.goals, other: savedGoals.other)
        goalsEditor = editor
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

struct ProfileBackground: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                stops: [
                    .init(color: SalisColors.glowTop, location: 0),
                    .init(color: SalisColors.navy800, location: 0.45),
                    .init(color: SalisColors.glowBottom, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Circle().fill(SalisColors.coral500).opacity(0.35)
                .frame(width: 280, height: 280).blur(radius: 70)
                .offset(x: -120, y: 120)
            GeometryReader { geo in
                Circle().fill(SalisColors.indigo400).opacity(0.6)
                    .frame(width: 320, height: 320).blur(radius: 80)
                    .offset(x: geo.size.width - 160, y: 420)
            }
            Circle().fill(SalisColors.yellow500).opacity(0.18)
                .frame(width: 200, height: 200).blur(radius: 70)
                .offset(x: 40, y: 700)
        }
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct ProfileTopBar: View {
    let onBack: () -> Void

    var body: some View {
        ZStack {
            Text("حسابي", comment: "عنوان صفحة الحساب (7-A)")
                .font(SalisFont.title)
                .foregroundStyle(SalisColors.indigo50)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button {
                    onBack()
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(SalisColors.indigo50)
                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                        .background(SalisColors.indigo50.opacity(SalisIcon.buttonBackgroundOpacity), in: Circle())
                        .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(GroupTapStyle())
                .accessibilityLabel(Text("رجوع", comment: "زر الرجوع في صفحة الحساب"))

                Spacer()
            }
        }
        .padding(.horizontal, SalisSpacing.screenMargin)
        .padding(.vertical, SalisSpacing.xs)
    }
}

struct ProfileHeader: View {
    let avatar: Avatar
    let name: String
    let onEditAvatar: () -> Void
    let onEditName: () -> Void

    private let avatarSize: CGFloat = 112

    var body: some View {
        VStack(spacing: SalisSpacing.sm) {
            avatarButton
            nameRow
        }
        .frame(maxWidth: .infinity)
        .padding(.top, SalisSpacing.md)
    }

    private var avatarButton: some View {
        Button {
            onEditAvatar()
        } label: {
            PlayerAvatar(avatar: avatar, size: avatarSize)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "pencil")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(SalisColors.navy800)
                        .frame(width: SalisSize.iconButton, height: SalisSize.iconButton)
                        .background(SalisColors.yellow500, in: Circle())
                        .overlay(Circle().strokeBorder(SalisColors.navy700, lineWidth: 4))
                }
        }
        .buttonStyle(GroupTapStyle())
        .accessibilityLabel(Text("غيّر الشخصية", comment: "زر تغيير الأفاتار في صفحة الحساب"))
        .accessibilityValue(Text(avatar.accessibilityName))
    }

    private var nameRow: some View {
        HStack(spacing: SalisSpacing.xs) {
            Group {
                if name.isEmpty {
                    Text("اسمك", comment: "يطلع مكان الاسم لو المستخدم ما كتب اسمه")
                        .foregroundStyle(SalisColors.indigo200)
                } else {
                    Text(verbatim: name)
                        .foregroundStyle(SalisColors.indigo50)
                }
            }
            .font(SalisFont.largeTitle)
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            Button {
                onEditName()
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(SalisColors.indigo200)
                    .frame(width: SalisSize.minTouchTarget, height: SalisSize.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(GroupTapStyle())
            .accessibilityLabel(Text("عدّل الاسم", comment: "زر تعديل الاسم في صفحة الحساب"))
        }
        .padding(.leading, SalisSize.minTouchTarget)
        .contentShape(Rectangle())
        .onTapGesture { onEditName() }
    }
}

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
