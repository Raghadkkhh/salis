//
//  MyGoalsSection.swift
//  salis
//
//  قسم «أهدافي» في صفحة حسابي (7-A): يعرض الأهداف اللي اختارها المستخدم في الأونبوردنق
//  (والهدف اللي كتبه بنفسه في «هدف آخر») مع زر «تعديل» يفتح صفحة الأهداف نفسها.
//

import SwiftUI

/// الأهداف المحفوظة في الجوال (نفس مفاتيح الأونبوردنق).
struct ProfileGoals: Equatable {
    var goals: [Goal] = []
    var other: String = ""

    var isEmpty: Bool { goals.isEmpty && other.isEmpty }

    static func load(from defaults: UserDefaults = .standard) -> ProfileGoals {
        let raw = defaults.stringArray(forKey: "salis.onboarding.goals") ?? []
        let other = (defaults.string(forKey: OnboardingViewModel.otherGoalKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return ProfileGoals(goals: Goal.allCases.filter { raw.contains($0.rawValue) }, other: other)
    }
}

struct MyGoalsSection: View {
    let saved: ProfileGoals
    let onEdit: () -> Void

    var body: some View {
        ProfileCardSection(
            icon: "scope",
            title: LocalizedStringResource("أهدافي", comment: "عنوان قسم الأهداف في صفحة حسابي"),
            accessory: {
                Button(action: onEdit) {
                    HStack(spacing: 6) {
                        Text("تعديل", comment: "زر تعديل الأهداف")
                            .font(SalisFont.caption)
                            .fontWeight(.semibold)
                        Image(systemName: "pencil")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(SalisColors.indigo200)
                    .frame(minWidth: SalisSize.minTouchTarget, minHeight: SalisSize.secondaryButtonHeight - 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("عدّل أهدافي", comment: "VoiceOver لزر تعديل الأهداف"))
            },
            content: {
                if saved.isEmpty {
                    Text("ما حددت أهدافك للحين. اضغط «تعديل» عشان تختارها.", comment: "لما ما فيه أهداف محفوظة")
                        .font(SalisFont.secondary)
                        .foregroundStyle(SalisColors.indigo200)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(spacing: SalisSpacing.xs) {
                        ForEach(saved.goals) { goal in
                            MyGoalRow(color: goal.badgeColor) {
                                Text(goal.title)
                            }
                        }
                        if !saved.other.isEmpty {
                            MyGoalRow(color: SalisColors.indigo400) {
                                Text(verbatim: saved.other)
                            }
                        }
                    }
                }
            }
        )
    }
}

private struct MyGoalRow<Label: View>: View {
    let color: Color
    @ViewBuilder var label: () -> Label

    var body: some View {
        HStack(spacing: SalisSpacing.sm) {
            RoundedRectangle(cornerRadius: SalisRadius.badge, style: .continuous)
                .fill(color)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
            label()
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo50)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, SalisSpacing.xs)
        .padding(.horizontal, SalisSpacing.sm)
        .frame(minHeight: 48)
        .background(SalisColors.glowBottom.opacity(0.35), in: RoundedRectangle(cornerRadius: SalisRadius.button, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
