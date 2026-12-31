//
//  OnboardingViews.swift
//  salis
//
//  The four onboarding screens:
//  0-A أهلا → 0-B الدعاء → 0-C قبل ما نبدأ → 0-D حدد أهدافك
//
import SwiftUI

struct PrayerView: View {
    let viewModel: OnboardingViewModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GlowBackground(variant: .prayer)

            GeometryReader { geo in
                let k = min(max(geo.size.height / OnboardingLayout.designSafeHeight, 0.8), 1.15)

                VStack(spacing: 0) {
                    VStack(spacing: 25 * k) {
                        ForEach(viewModel.phrases) { phrase in
                            HStack(alignment: .center, spacing: 8) {
                                Text(phrase.text)
                                    .font(AppFont.text(.title, .bold))
                                    .foregroundStyle(colorScheme == .dark ? Color.yellow500 : Color(red: 143/255, green: 91/255, blue: 0))
                                Text(verbatim: "\u{200F}﴿\(phrase.ayah)﴾\u{200F}")
                                    .font(AppFont.text(.subheadline))
                                    .foregroundStyle(colorScheme == .dark ? Color.yellow600 : Color(red: 143/255, green: 91/255, blue: 0).opacity(0.7))
                                    .accessibilityHidden(true)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Text(L10n.Prayer.reference)
                        .font(AppFont.text(.footnote))
                        .foregroundStyle(Color.textHint)
                        .padding(.top, 49 * k)

                    Spacer(minLength: 0)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, OnboardingLayout.margin)
                .padding(.top, 209 * k)
                .opacity(viewModel.isVerseVisible ? 1 : 0)
                .offset(y: viewModel.isVerseVisible || reduceMotion ? 0 : 10)
                .animation(.easeOut(duration: reduceMotion ? 0.3 : 1.4), value: viewModel.isVerseVisible)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.prayerTapped()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text(L10n.Prayer.accessibilityHint))
        .accessibilityAction {
            viewModel.prayerTapped()
        }
        .onAppear {
            viewModel.prayerAppeared()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(title: L10n.Common.continueAction) {
                viewModel.prayerTapped()
            }
            .opacity(viewModel.isVerseVisible ? 1 : 0)
            .animation(.easeOut(duration: reduceMotion ? 0.3 : 1.4), value: viewModel.isVerseVisible)
        }
    }
}

struct BeforeWeStartView: View {
    let viewModel: OnboardingViewModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.BeforeWeStart.title)
                        .font(AppFont.text(.subheadline, .bold))
                        .foregroundStyle(colorScheme == .dark ? Color.yellow500 : Color(red: 143/255, green: 91/255, blue: 0))
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.BeforeWeStart.subtitle)
                        .font(AppFont.text(.subheadline, .bold))
                        .foregroundStyle(colorScheme == .dark ? Color.yellow500 : Color.indigo100)
                }
                .padding(.top, 21)
                .padding(.horizontal, 30)

                VStack(spacing: 18) {
                    ForEach(Array(viewModel.phrases.enumerated()), id: \.element.id) { index, phrase in
                        VerseRow(
                            phrase: phrase,
                            showPhrase: index < viewModel.visiblePhrases,
                            showMeaning: index < viewModel.visibleMeanings,
                            reduceMotion: reduceMotion
                        )
                    }
                }
                .background(alignment: .leading) {
                    Rectangle()
                        .fill(colorScheme == .dark ? Color.indigo500 : Color.glowTop)
                        .frame(width: 2)
                        .padding(.top, 47)
                        .padding(.bottom, 2)
                        .padding(.leading, 11)
                        .accessibilityHidden(true)
                }
                .padding(.top, 33)
                .padding(.leading, 30)
                .padding(.trailing, 44)
                .contentShape(Rectangle())
                .onTapGesture {
                    viewModel.showAllCards()
                }

                Text(L10n.BeforeWeStart.note)
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 36)
                    .padding(.top, 27)
                    .padding(.bottom, 8)
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(title: L10n.Common.continueAction, hint: Text(L10n.BeforeWeStart.continueHint)) {
                viewModel.beforeWeStartContinueTapped()
            }
        }
        .background {
            GlowBackground(variant: .reflection)
        }
        .onAppear {
            viewModel.cardsAppeared(showAllAtOnce: voiceOverEnabled)
        }
    }
}

private struct VerseRow: View {
    let phrase: VersePhrase
    let showPhrase: Bool
    let showMeaning: Bool
    let reduceMotion: Bool
    @Environment(\.colorScheme) private var colorScheme

    private let cardShape = RoundedRectangle(cornerRadius: 16, style: .continuous)
    private let markerShape = RoundedRectangle(cornerRadius: 7, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            markerShape
                .fill(showPhrase ? Color.yellow500 : Color.navy700)
                .overlay(markerShape.stroke(colorScheme == .dark ? Color.navy800 : Color.glowTop, lineWidth: 3))
                .frame(width: 24, height: 24)
                .padding(.top, 35)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(phrase.text)
                    .font(AppFont.text(.title2, .bold))
                    .foregroundStyle(colorScheme == .dark ? Color.yellow500 : Color(red: 143/255, green: 91/255, blue: 0))
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(showPhrase ? 1 : 0)
                    .offset(y: showPhrase || reduceMotion ? 0 : 8)

                Text(phrase.meaning)
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(showMeaning ? 1 : 0)
                    .offset(y: showMeaning || reduceMotion ? 0 : 8)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 109, alignment: .topLeading)
            .background(
                cardShape
                    .fill(Color.cardSurface)
                    .overlay(cardShape.stroke(colorScheme == .dark ? Color.indigo500 : Color.glowTop, lineWidth: 1))
                    .opacity(showPhrase ? 1 : 0)
            )
        }
        .animation(.easeOut(duration: reduceMotion ? 0.3 : 0.7), value: showPhrase)
        .animation(.easeOut(duration: reduceMotion ? 0.3 : 0.7), value: showMeaning)
        .accessibilityElement(children: .combine)
        .accessibilityHidden(!showPhrase)
    }
}

struct GoalsView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.Goals.title)
                        .font(AppFont.text(.title2, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.Goals.subtitle)
                        .font(AppFont.text(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 37)
                .padding(.horizontal, 26)

                VStack(spacing: 15) {
                    ForEach(viewModel.goals) { goal in
                        GoalRow(goal: goal, isSelected: viewModel.isSelected(goal)) {
                            viewModel.toggle(goal)
                        }
                    }
                    OtherGoalRow(viewModel: viewModel)
                        .id("otherGoal")
                }
                .padding(.top, 44)
                .padding(.horizontal, OnboardingLayout.margin)

                Text(L10n.Goals.counter(selected: viewModel.selectedCount.arabicDigits,
                                        total: (viewModel.goals.count + 1).arabicDigits))
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textHint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)

                Text(L10n.Goals.otherNote)
                    .font(AppFont.text(.footnote))
                    .foregroundStyle(Color.textHint)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 26)
                    .padding(.top, 14)
                    .padding(.bottom, viewModel.isOtherSelected ? 90 : 16)
            }
        }
        .onChange(of: viewModel.isOtherSelected) { _, isOn in
            guard isOn else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(250))
                withAnimation { proxy.scrollTo("otherGoal", anchor: .center) }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomButton(
                title: L10n.Common.continueAction,
                hint: viewModel.canFinish ? nil : Text(L10n.Goals.disabledHint),
                isEnabled: viewModel.canFinish
            ) {
                viewModel.finishTapped()
            }
        }
        .background {
            GlowBackground(variant: .goals)
        }
        }
    }
}

/// خيار «هدف آخر»: لما يتحدد يظهر حقل يكتب فيه المستخدم هدفه
private struct OtherGoalRow: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var isFocused: Bool
    @Environment(\.colorScheme) private var colorScheme

    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        let isSelected = viewModel.isOtherSelected
        VStack(spacing: 10) {
            Button {
                viewModel.toggleOther()
                isFocused = viewModel.isOtherSelected
            } label: {
                HStack(spacing: 14) {
                    Text(verbatim: (viewModel.goals.count + 1).arabicDigits)
                        .font(AppFont.text(.footnote, .bold))
                        .foregroundStyle(colorScheme == .dark ? Color.navy800 : Color.indigo50)
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.indigo300))
                        .accessibilityHidden(true)

                    Text(L10n.Goals.other)
                        .font(AppFont.text(.subheadline, isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected || colorScheme == .light ? Color.textPrimary : Color.textSecondary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    GoalCheckbox(isOn: isSelected)
                }
                .contentShape(shape)
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(isSelected ? L10n.Goals.selected : L10n.Goals.notSelected))
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])

            if isSelected {
                TextField(text: $viewModel.otherGoalText, axis: .vertical) {
                    Text(L10n.Goals.otherPlaceholder)
                }
                .font(AppFont.text(.subheadline))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(1...3)
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit { isFocused = false }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.coral500.opacity(0.6), lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 60)
        .background(shape.fill(Color.cardSurface))
        .overlay(
            shape.strokeBorder(isSelected ? Color.coral500 : (colorScheme == .dark ? Color.indigo500 : Color.glowTop),
                               lineWidth: isSelected ? 1.5 : 1)
        )
        .sensoryFeedback(.selection, trigger: isSelected)
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

private struct GoalRow: View {
    let goal: Goal
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(verbatim: goal.position.arabicDigits)
                    .font(AppFont.text(.footnote, .bold))
                    .foregroundStyle(colorScheme == .dark ? Color.navy800 : Color.indigo50)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(goal.badgeColor))
                    .accessibilityHidden(true)

                Text(goal.title)
                    .font(AppFont.text(.subheadline, isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected || colorScheme == .light ? Color.textPrimary : Color.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GoalCheckbox(isOn: isSelected)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
            .background(shape.fill(Color.cardSurface))
            .overlay(
                shape.strokeBorder(isSelected ? Color.coral500 : (colorScheme == .dark ? Color.indigo500 : Color.glowTop),
                                   lineWidth: isSelected ? 1.5 : 1)
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(isSelected ? L10n.Goals.selected : L10n.Goals.notSelected))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .sensoryFeedback(.selection, trigger: isSelected)
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

extension Goal {
    var badgeColor: Color {
        switch self {
        case .strategies: return Color.yellow500
        case .confidence: return Color.coral500
        case .dailyConversations: return Color(red: 166/255, green: 162/255, blue: 236/255)
        case .professional: return Color.indigo300
        case .consistency: return Color.yellow100
        }
    }
}

#Preview("0-B") {
    PrayerView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}

#Preview("0-C") {
    BeforeWeStartView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}

#Preview("0-D") {
    GoalsView(viewModel: OnboardingViewModel(onFinish: { _ in })).salisPreview()
}
