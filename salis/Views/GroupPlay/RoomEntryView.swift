//
//  RoomEntryView.swift
//  salis
//
//  10-0: before the lobby. The player creates a new room or joins one with a 4-digit code.
//  One screen for both group games (قول بس لا تقول and الديوانية).
//

import SwiftUI

// MARK: - Group games

enum GroupGame {
    case taboo
    case diwaniya

    var title: String {
        switch self {
        case .taboo: "قول بس لا تقول"
        case .diwaniya: "الديوانية"
        }
    }

    var subtitle: String {
        switch self {
        case .taboo: "اشرح الكلمة لفريقك بدون الكلمات الممنوعة"
        case .diwaniya: "سوالف ومواقف تتمرن عليها مع أصحابك"
        }
    }
}

// MARK: - Screen

struct RoomEntryView: View {

    var game: GroupGame
    var onBack: () -> Void
    var onCreate: () -> Void
    /// Gets the 4-digit code in Arabic digits, e.g. ٤٨٢٧
    var onJoin: (String) -> Void
    /// Real rooms only: is there a room with this code? No → a note under the boxes, no lobby.
    var checkRoom: ((String) async -> Bool)?

    init(game: GroupGame = .taboo,
         onBack: @escaping () -> Void = {},
         onCreate: @escaping () -> Void = {},
         onJoin: @escaping (String) -> Void = { _ in },
         checkRoom: ((String) async -> Bool)? = nil) {
        self.game = game
        self.onBack = onBack
        self.onCreate = onCreate
        self.onJoin = onJoin
        self.checkRoom = checkRoom
    }

    @State private var code = ""
    @State private var isChecking = false
    @State private var noRoom = false
    @FocusState private var isCodeFocused: Bool

    private let codeLength = 4
    private var isCodeComplete: Bool { code.count == codeLength }

    var body: some View {
        ZStack {
            GroupBackground()

            VStack(spacing: 0) {
                HStack {
                    IconButton(systemName: "chevron.backward", action: onBack)
                    Spacer()
                }
                .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 24) {
                        gameCard
                        createSection
                        orDivider
                        joinSection
                    }
                    .padding(.top, 24)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
            .padding(.horizontal, GroupTheme.margin)
        }
    }

    // MARK: Game card

    private var gameCard: some View {
        HStack(spacing: GroupTheme.padding) {
            VStack(alignment: .leading, spacing: 6) {
                Text(game.title)
                    .font(GroupTheme.title.weight(.bold))
                    .foregroundStyle(GroupTheme.text)
                Text(game.subtitle)
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            CardsIllustration()
        }
        .padding(GroupTheme.padding)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(GroupTheme.modal, in: .rect(cornerRadius: GroupTheme.radiusCard))
    }

    // MARK: Create a room

    private var createSection: some View {
        VStack(spacing: GroupTheme.gutter) {
            Button(action: onCreate) {
                Text("أنشئ غرفة")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText)
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.mainButtonHeight)
                    .background(GroupTheme.button, in: .rect(cornerRadius: GroupTheme.radiusButton))
            }
            Text("وشارك الرمز مع أصحابك")
                .font(GroupTheme.caption)
                .foregroundStyle(GroupTheme.textHint)
        }
    }

    // MARK: "or"

    private var orDivider: some View {
        HStack(spacing: GroupTheme.gutter) {
            Rectangle().fill(GroupTheme.border).frame(height: 1)
            Text("أو")
                .font(GroupTheme.secondary)
                .foregroundStyle(GroupTheme.textHint)
            Rectangle().fill(GroupTheme.border).frame(height: 1)
        }
    }

    // MARK: Join with a code

    private var joinSection: some View {
        VStack(alignment: .leading, spacing: GroupTheme.gutter) {
            Text("ادخل رمز الغرفة")
                .font(.system(.subheadline, weight: .bold))
                .foregroundStyle(GroupTheme.text)

            codeBoxes

            if noRoom {
                Text("ما فيه غرفة بهالرمز، الرمز صحيح؟")
                    .font(GroupTheme.caption.weight(.semibold))
                    .foregroundStyle(GroupTheme.button)
                    .transition(.opacity)
            }

            Button {
                join()
            } label: {
                // Before the code is complete: muted yellow. Complete: full yellow.
                Text(isChecking ? "نبحث عن الغرفة…" : "ادخل")
                    .font(GroupTheme.buttonFont)
                    .foregroundStyle(GroupTheme.buttonText.opacity(isCodeComplete ? 1 : 0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: GroupTheme.secondaryButtonHeight)
                    .background(GroupTheme.button.opacity(isCodeComplete ? 1 : 0.35),
                                in: .rect(cornerRadius: GroupTheme.radiusButton))
                    .animation(.easeOut(duration: 0.2), value: isCodeComplete)
            }
            .disabled(!isCodeComplete || isChecking)
        }
        .animation(.easeOut(duration: 0.2), value: noRoom)
    }

    private func join() {
        isCodeFocused = false
        guard let checkRoom else { onJoin(code); return }
        let typed = code
        isChecking = true
        noRoom = false
        Task {
            let found = await checkRoom(typed)
            isChecking = false
            if found { onJoin(typed) } else { noRoom = true }
        }
    }

    /// Four boxes over one hidden text field. Numbers read left to right.
    private var codeBoxes: some View {
        ZStack {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($isCodeFocused)
                .opacity(0.01)
                .onChange(of: code) { _, newValue in
                    noRoom = false
                    code = String(RoomCode.arabicDigits(newValue).prefix(codeLength))
                    if code.count == codeLength { isCodeFocused = false }   // all 4 digits: keyboard down
                }

            HStack(spacing: GroupTheme.gutter) {
                ForEach(0..<codeLength, id: \.self) { index in
                    CodeBox(digit: digit(at: index),
                            isActive: isCodeFocused && index == min(code.count, codeLength - 1))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .contentShape(Rectangle())
            .onTapGesture { isCodeFocused = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("رمز الغرفة")
        .accessibilityValue(code.isEmpty ? "فاضي" : code)
    }

    private func digit(at index: Int) -> String {
        guard index < code.count else { return "" }
        return String(code[code.index(code.startIndex, offsetBy: index)])
    }
}

// MARK: - Code box

private struct CodeBox: View {
    let digit: String
    let isActive: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: GroupTheme.radiusButton)
                .fill(GroupTheme.card)
            RoundedRectangle(cornerRadius: GroupTheme.radiusButton)
                .strokeBorder(isActive ? GroupTheme.highlight : GroupTheme.border,
                              lineWidth: isActive ? GroupTheme.selectedBorderWidth : GroupTheme.borderWidth)
            if digit.isEmpty {
                if isActive {
                    Rectangle()
                        .fill(GroupTheme.highlight)
                        .frame(width: 2, height: 28)
                }
            } else {
                Text(digit)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(GroupTheme.text)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 64)
    }
}

// MARK: - Preview

#Preview {
    RoomEntryView()
        .environment(\.layoutDirection, .rightToLeft)
}
