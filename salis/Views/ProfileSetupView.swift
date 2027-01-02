//
//  ProfileSetupView.swift.swift
//  salis
//
//  Created by Raghad Alsnaie on 28/12/2026.
//

import SwiftUI

struct ProfileSetupView: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var isNameFocused: Bool

    private let fieldShape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("عرّفنا على نفسك")
                        .font(AppFont.text(.title2, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("اختر شخصيتك واكتب اسمك. يطلع للي يلعبون معك، ويظهر في بعض جمل التمرين.")
                        .font(AppFont.text(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 37)
                .padding(.horizontal, 26)

                // Its own view: typing the name redraws only the field, not the 9 pictures
                ProfileAvatarGrid(viewModel: viewModel)
                .padding(.top, 24)
                .padding(.horizontal, OnboardingLayout.margin)

                nameField
                    .padding(.top, 24)
                    .padding(.horizontal, OnboardingLayout.margin)
                    .padding(.bottom, 24)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(
                title: "يلا نبدأ",
                hint: viewModel.canFinishProfile ? nil : Text("اكتب اسمك عشان تكمل"),
                isEnabled: viewModel.canFinishProfile
            ) {
                isNameFocused = false
                viewModel.profileFinishTapped()
            }
        }
        .background {
            GlowBackground(variant: .goals)
        }
    }

    private var nameField: some View {
        TextField(
            text: $viewModel.draftName,
            prompt: Text("اكتب اسمك").foregroundStyle(Color.textHint)
        ) {
            Text("الاسم")
        }
        .font(AppFont.text(.body))
        .foregroundStyle(Color.textPrimary)
        .multilineTextAlignment(.trailing)
        .environment(\.layoutDirection, .leftToRight)
        .focused($isNameFocused)
        .autocorrectionDisabled()
        .submitLabel(.done)
        .onSubmit { isNameFocused = false }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(fieldShape.fill(Color.cardSurface))
        .overlay(
            fieldShape.strokeBorder(isNameFocused ? Color.yellow500 : Color.indigo500, lineWidth: isNameFocused ? 1.5 : 1)
        )
    }
}

/// The avatar choices. Separate from the name field so each letter typed doesn't redraw them.
private struct ProfileAvatarGrid: View {
    @Bindable var viewModel: OnboardingViewModel
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Avatar.allCases) { avatar in
                avatarTile(avatar)
            }
        }
    }

    private func avatarTile(_ avatar: Avatar) -> some View {
        let isSelected = viewModel.avatar == avatar
        return Button {
            viewModel.avatar = avatar
        } label: {
            PlayerAvatar(avatar: avatar, size: 64)
                .padding(4)
                .overlay(
                    Circle().strokeBorder(isSelected ? Color.yellow500 : Color.clear, lineWidth: 3)
                )
                .opacity(isSelected ? 1 : 0.65)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(avatar.accessibilityName))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .sensoryFeedback(.selection, trigger: isSelected)
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }

}

#Preview {
    ProfileSetupView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}
