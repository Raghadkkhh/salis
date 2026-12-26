//
//  TabooDiscussionBreak.swift
//  salis
//
//  10-G: a short break between turns, on every phone.
//  No timer: players talk as long as they like. The break ends for everyone when
//  anyone taps "كمّلوا اللعب". Then a random player explains next, and the new
//  turn's timer starts only when that turn begins.
//

import SwiftUI

struct TabooDiscussionBreak: View {
    /// Who just explained.
    let explainer: LobbyPlayer
    /// How many words the others guessed in that turn.
    let wordsGuessed: Int
    /// Called when anyone taps "كمّلوا اللعب".
    var onDone: () -> Void = {}

    @State private var appeared = false
    @State private var isDone = false

    private var summary: String {
        if wordsGuessed == 0 { return "ما أحد خمّن كلمة من شرح \(explainer.name)" }
        let words = TabooMyTurnView.wordsPhrase(wordsGuessed)
        return "خمّنتوا \(words) من شرح \(explainer.name)"
    }

    var body: some View {
        ZStack {
            GroupTheme.dim
                .ignoresSafeArea()

            card
                .padding(.horizontal, SalisSpacing.lg)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { appeared = true }
        }
        .sensoryFeedback(.warning, trigger: appeared) { _, shown in shown }
    }

    private var card: some View {
        VStack(spacing: SalisSpacing.md) {
            Text("💬")
                .font(.system(size: 44))
                .frame(width: 88, height: 88)
                .background(GroupTheme.indigo.opacity(0.35), in: Circle())
                .accessibilityHidden(true)

            Text("وقت النقاش")
                .font(GroupTheme.largeTitle)
                .foregroundStyle(GroupTheme.text)
                .accessibilityAddTraits(.isHeader)

            Text(summary)
                .font(GroupTheme.body)
                .foregroundStyle(GroupTheme.textSecondary)
                .multilineTextAlignment(.center)

            Text("وش كان صعب؟ وش ساعدكم تخمّنون؟")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textHint)
                .multilineTextAlignment(.center)

            Text("خذوا راحتكم، وأي أحد يضغط «كمّلوا اللعب» تبدأ الجولة الجاية للكل")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textHint)
                .multilineTextAlignment(.center)

            Button(action: finish) {
                Text("كمّلوا اللعب")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
            .accessibilityHint("ينهي النقاش ويبدأ الجولة الجاية للكل")

            Text("الجولة الجاية يشرح فيها شخص عشوائي")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textHint)
        }
        .padding(SalisSpacing.xl)
        .frame(maxWidth: .infinity)
        .background(GroupTheme.modal, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(GroupTheme.border, lineWidth: 1))
    }

    private func finish() {
        guard !isDone else { return }
        isDone = true
        onDone()
    }
}

#Preview("10-G وقت النقاش") {
    ZStack {
        GroupBackground()
        TabooDiscussionBreak(explainer: TabooGameView.samplePlayers(me: 0)[0], wordsGuessed: 3)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}

#Preview("10-G ما أحد خمّن") {
    ZStack {
        GroupBackground()
        TabooDiscussionBreak(explainer: TabooGameView.samplePlayers(me: 0)[1], wordsGuessed: 0)
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
