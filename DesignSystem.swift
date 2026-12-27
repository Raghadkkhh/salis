//
//  DesignSystem.swift
//  salis
//
//  The shared look of سلس, from the prototype and Apple's Human Interface Guidelines:
//  Dynamic Type text styles, the yellow button, chips, checkboxes and the backgrounds.
//  Colours come from Assets.xcassets ("Yellow500" → Color.yellow500).
//

import Foundation
import SwiftUI
import UIKit

// MARK: - Text colours

extension Color {
    /// Titles and selected goal text
    static var textPrimary: Color { Color.indigo50 }
    /// Body text, verse meanings, unselected goals
    static var textSecondary: Color { Color.indigo100 }
    /// Notes, the sura reference and the counter
    static var textHint: Color { Color.indigo200 }
}

// MARK: - Fonts

/// SF Arabic (the iPhone's own font), as in the prototype.
/// Everything uses Apple's text styles, so it follows the user's text size setting.
enum AppFont {
    /// A standard text style, e.g. AppFont.text(.subheadline, .bold).
    static func text(_ style: Font.TextStyle, _ weight: Font.Weight = .regular) -> Font {
        .system(style, design: .default, weight: weight)
    }

    /// A custom size that still grows with Dynamic Type (used for the large app name).
    static func scaled(_ size: CGFloat, _ weight: UIFont.Weight = .regular,
                       relativeTo style: UIFont.TextStyle = .largeTitle) -> Font {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return Font(UIFontMetrics(forTextStyle: style).scaledFont(for: base))
    }
}

// MARK: - Layout (from the prototype, iPhone 390 × 844)

enum OnboardingLayout {
    /// Height of the safe area on the prototype phone (844 − 47 top − 34 bottom).
    static let designSafeHeight: CGFloat = 763
    /// Side margin of cards and goal rows.
    static let margin: CGFloat = 20
    /// Side margin of the yellow button.
    static let buttonMargin: CGFloat = 48
    /// Space between the button and the home indicator area.
    static let buttonBottom: CGFloat = 29
}

// MARK: - Yellow button

/// 54 pt tall (above the 44 pt minimum tap size), corner radius 12, Headline text.
/// Liquid Glass tinted yellow keeps the prototype's colour; set `useLiquidGlass` to false for flat.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryButton(configuration: configuration)
    }
}

private struct PrimaryButton: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let useLiquidGlass = true
    private let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

    var body: some View {
        label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, isPressed in
                isPressed
            }
    }

    @ViewBuilder
    private var label: some View {
        let text = configuration.label
            .font(AppFont.text(.headline))
            .foregroundStyle((colorScheme == .dark ? Color.navy800 : Color.indigo50).opacity(isEnabled ? 1 : 0.55))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .contentShape(shape)

        if !isEnabled {
            text
                .background(shape.fill(Color.yellow500.opacity(0.45)))
        } else if useLiquidGlass {
            text
                .background(shape.fill(Color.yellow500))
                .glassEffect(.regular.tint(Color.yellow500).interactive(), in: shape)
        } else {
            text
                .background(shape.fill(configuration.isPressed ? Color.yellow600 : Color.yellow500))
        }
    }
}

/// The yellow button as placed in the prototype: 48 pt from the sides,
/// 29 pt above the home indicator area.
struct BottomButton: View {
    let title: LocalizedStringResource
    var hint: Text? = nil
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(!isEnabled)
        .accessibilityHint(hint ?? Text(verbatim: ""))
        .padding(.horizontal, OnboardingLayout.buttonMargin)
        .padding(.top, 12)
        .padding(.bottom, OnboardingLayout.buttonBottom)
    }
}

// MARK: - Chip (welcome screen)

struct TagChip: View {
    let title: LocalizedStringResource
    let dot: Color

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(dot)
                .frame(width: 7, height: 7)
                .accessibilityHidden(true)
            Text(title)
                .font(AppFont.text(.caption, .medium))
                .foregroundStyle(Color.indigo50)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 8)
        .frame(minHeight: 33)
        .background(
            Capsule()
                .fill(Color.navy700)
                .overlay(Capsule().stroke(Color.indigo500, lineWidth: 1))
        )
    }
}

// MARK: - Checkbox (goal rows)

struct GoalCheckbox: View {
    let isOn: Bool
    @Environment(\.colorScheme) private var colorScheme
    /// Round in light mode (as in the light design), rounded square in dark mode.
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: colorScheme == .dark ? 7 : 12, style: colorScheme == .dark ? .continuous : .circular)
    }

    var body: some View {
        ZStack {
            if isOn {
                shape.fill(Color.coral500)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(colorScheme == .dark ? Color.navy800 : Color.indigo50)
            } else {
                shape.strokeBorder(colorScheme == .dark ? Color.indigo400 : Color(red: 166/255, green: 162/255, blue: 236/255), lineWidth: 1.5)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

// MARK: - Backgrounds

/// Splash, welcome and home: solid navy.
struct WelcomeBackground: View {
    var body: some View {
        Color.navy800
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// 0-B, 0-C, 0-D: purple top, navy middle, warm dark bottom, pink glow left, blue glow right.
struct GlowBackground: View {
    enum Variant { case prayer, reflection, goals }
    var variant: Variant = .reflection
    @Environment(\.colorScheme) private var colorScheme

    private var pinkY: CGFloat { variant == .prayer ? 0.31 : 0.21 }
    private var blueY: CGFloat { variant == .prayer ? 0.69 : 0.71 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            if colorScheme == .dark {
                darkGlow(w)
            } else {
                lightGlow(w)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func darkGlow(_ w: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color.glowTop, location: 0),
                    .init(color: Color.navy800, location: 0.45),
                    .init(color: Color.navy800, location: 0.62),
                    .init(color: Color.glowBottom, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            RadialGradient(colors: [Color.glowRose, Color.glowRose.opacity(0)],
                           center: UnitPoint(x: 0, y: pinkY),
                           startRadius: 0, endRadius: w * 0.75)
            RadialGradient(colors: [Color.glowPlum, Color.glowPlum.opacity(0)],
                           center: UnitPoint(x: 1, y: blueY),
                           startRadius: 0, endRadius: w * 0.7)
        }
    }

    /// Light mode, measured from the light design: lavender top, coral glow on the left,
    /// indigo glow on the right and a soft yellow glow at the bottom.
    private func lightGlow(_ w: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color.welcomeTop, location: 0),
                    .init(color: Color.navy700, location: 0.5),
                    .init(color: Color.welcomeBottom, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            RadialGradient(colors: [Color.coral500.opacity(0.22), Color.coral500.opacity(0)],
                           center: UnitPoint(x: 0, y: 0.31),
                           startRadius: 0, endRadius: w * 0.7)
            RadialGradient(colors: [Color.indigo400.opacity(0.23), Color.indigo400.opacity(0)],
                           center: UnitPoint(x: 1, y: 0.68),
                           startRadius: 0, endRadius: w * 0.74)
            RadialGradient(colors: [Color.yellow500.opacity(0.1), Color.yellow500.opacity(0)],
                           center: UnitPoint(x: 0.35, y: 0.93),
                           startRadius: 0, endRadius: w * 0.55)
        }
    }
}

// MARK: - Preview helper

extension View {
    func salisPreview() -> some View {
        self
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "ar"))
            
    }
}
