//
//  ProfileView.swift
//  salis
//
//  صفحة «حسابي» (7-A): تجمع القطع وتربطها بـ ProfileViewModel.
//  الترتيب: الشريط العلوي ← الأفاتار والاسم ← «رحلتي» ← النجوم ← السلسلة ← الشارات ← التواصل.
//  وفوقها نافذة «اختر شخصيتك» (7-B) لما تنفتح.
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
            // لما تنفتح نافذة الأفاتار: الصفحة وراها تتغبّش وما تنضغط
            .blur(radius: viewModel.isAvatarPickerPresented ? 10 : 0)
            .allowsHitTesting(!viewModel.isAvatarPickerPresented)
            .accessibilityHidden(viewModel.isAvatarPickerPresented)

            if viewModel.isAvatarPickerPresented {
                AvatarPickerOverlay(
                    selected: viewModel.avatar,
                    onSelect: { viewModel.select($0) },
                    onClose: { setPicker(visible: false) }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.95)))
                .zIndex(1)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { viewModel.refresh() }
        .alert(Text("عدّل اسمك", comment: "عنوان نافذة تعديل الاسم"), isPresented: $viewModel.isRenamePresented) {
            // ⚠︎ نافذة تعديل الاسم مو مرسومة في التصميم: استخدمنا تنبيه iOS العادي
            TextField(text: $viewModel.draftName) {
                Text("اسمك", comment: "خانة كتابة الاسم")
            }
            Button(role: .cancel) { } label: {
                Text("إلغاء", comment: "زر إلغاء تعديل الاسم")
            }
            Button {
                viewModel.saveName()
            } label: {
                Text("حفظ", comment: "زر حفظ الاسم")
            }
        }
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
                onEditName: { viewModel.startRenaming() }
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
