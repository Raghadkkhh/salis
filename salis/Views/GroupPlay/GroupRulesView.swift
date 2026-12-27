//
//  GroupRulesView.swift
//  salis
//
//  "الشروط والأحكام": shown the first time someone opens each group game
//  (قول بس لا تقول and the Diwaniya, each on its own), because real people talk there.
//  Agreeing is a must: the button works only after ticking "قرأت الشروط وأوافق عليها".
//  It is a popup over the game, with no way past it but agreeing.
//  Once agreed it doesn't show again for that game on this phone.
//

import SwiftUI

struct GroupRulesView: View {
    var onAgree: () -> Void = {}
    var onNotNow: () -> Void = {}

    @State private var appeared = false
    @State private var ticked = false

    private let rules: [(icon: String, text: String)] = [
        ("hand.raised.fill", "احترم الكل: لا تسب، ولا تتنمر، ولا تسخر بالآخرين."),
        ("mic.slash.fill", "سَلس ما يسجّل الصوت ولا يحفظه."),
        ("rectangle.portrait.and.arrow.right", "سَلس مو مسؤول عن كلام المستخدمين، بس تقدر تطلع في أي وقت."),
        ("lock.fill", "لا تشارك معلومات شخصية (رقمك، حساباتك، مكانك).")
    ]

    var body: some View {
        ZStack {
            // A popup over the game: the game shows dimmed behind it
            GroupTheme.dim
                .ignoresSafeArea()

            VStack(spacing: GroupTheme.padding) {
                VStack(spacing: 6) {
                    Text("الشروط والأحكام")
                        .font(GroupTheme.title.weight(.bold))
                        .foregroundStyle(GroupTheme.text)
                        .accessibilityAddTraits(.isHeader)
                    Text("قبل ما تلعب مع الآخرين")
                        .font(GroupTheme.caption)
                        .foregroundStyle(GroupTheme.textSecondary)
                }
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: GroupTheme.gutter) {
                    ForEach(rules, id: \.text) { rule in
                        RuleRow(icon: rule.icon, text: rule.text)
                    }
                }

                agreeBox

                Button(action: onAgree) {
                    Text("أوافق، يلا نلعب")
                        .font(GroupTheme.buttonFont)
                        .foregroundStyle(GroupTheme.buttonText)
                        .frame(maxWidth: .infinity)
                        .frame(height: GroupTheme.mainButtonHeight)
                        .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
                }
                .disabled(!ticked)
                .opacity(ticked ? 1 : 0.4)
                .accessibilityHint(ticked ? "" : "علّم على «قرأت الشروط وأوافق عليها» أول")
            }
            .padding(SalisSpacing.lg)
            .frame(maxWidth: .infinity)
            .background(GroupTheme.modal, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(GroupTheme.border, lineWidth: 1))
            .padding(.horizontal, GroupTheme.margin)
            .scaleEffect(appeared ? 1 : 0.9)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { appeared = true }
        }
    }

    /// The person has to tick this before they can play.
    private var agreeBox: some View {
        Button {
            withAnimation(.easeOut(duration: 0.15)) { ticked.toggle() }
        } label: {
            HStack(spacing: GroupTheme.gutter) {
                Image(systemName: ticked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundStyle(ticked ? GroupTheme.button : GroupTheme.textSecondary)
                Text("قرأت الشروط وأوافق عليها")
                    .font(GroupTheme.body)
                    .foregroundStyle(GroupTheme.text)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: ticked)
        .accessibilityAddTraits(ticked ? .isSelected : [])
    }
}

private struct RuleRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: GroupTheme.gutter) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(GroupTheme.button)
                .frame(width: 32, height: 32)
                .background(GroupTheme.card2, in: Circle())
                .accessibilityHidden(true)
            Text(text)
                .font(GroupTheme.secondary)
                .foregroundStyle(GroupTheme.text)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 5)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Show it once, before any group game

/// Keys saved on the phone once the person agrees, one for each game.
enum GroupRules {
    static let tabooKey = "groupRulesAgreed.taboo"
    static let diwaniyaKey = "groupRulesAgreed.diwaniya"
}

private struct GroupRulesGate: ViewModifier {
    var onNotNow: () -> Void
    @AppStorage private var agreed: Bool

    init(key: String, onNotNow: @escaping () -> Void) {
        self.onNotNow = onNotNow
        self._agreed = AppStorage(wrappedValue: false, key)
    }

    func body(content: Content) -> some View {
        ZStack {
            content
            if !agreed {
                GroupRulesView(
                    onAgree: { withAnimation(.easeInOut(duration: 0.3)) { agreed = true } },
                    onNotNow: onNotNow
                )
                .transition(.opacity)
                .zIndex(10)
            }
        }
    }
}

extension View {
    /// Covers a group game with "الشروط والأحكام" until the person agrees
    /// (once per game, per phone). key: GroupRules.tabooKey or GroupRules.diwaniyaKey.
    func groupRulesGate(key: String, onNotNow: @escaping () -> Void) -> some View {
        modifier(GroupRulesGate(key: key, onNotNow: onNotNow))
    }
}

#Preview("الشروط والأحكام") {
    TabooLobbyView()
        .groupRulesGate(key: "preview.rules", onNotNow: {})
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
