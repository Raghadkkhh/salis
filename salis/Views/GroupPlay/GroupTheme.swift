//
//  GroupTheme.swift
//  salis
//
//  Short names for the group practice screens.
//  Every value comes from the team's Theme files (SalisColors, SalisFont, SalisSpacing,
//  SalisSize, SalisRadius, SalisBorder, SalisIcon), so there is one source for the whole app.
//

import SwiftUI
import UIKit

enum GroupTheme {

    // MARK: - Colors (SalisColors)

    static let background    = SalisColors.navy800      // #16115E main background
    static let glowTop       = SalisColors.glowTop      // #2C2690 top of the gradient
    static let glowBottom    = SalisColors.glowBottom   // #0B0830 bottom of the gradient

    static let card          = SalisColors.cardSurface  // #1E1870 cards
    static let card2         = SalisColors.navy700      // #221B70 nested cards
    static let modal         = SalisColors.navy600      // #241D7A windows and sheets
    static let border        = SalisColors.indigo500    // #3730AA card border

    static let button        = SalisColors.yellow500    // #FFC85C main buttons
    static let buttonText    = SalisColors.navy800      // #16115E text on yellow buttons
    static let highlight     = SalisColors.coral500     // #F4704F selection and current player
    static let cream         = SalisColors.yellow100    // #FFF1D2 word and topic cards

    static let indigo        = SalisColors.indigo400    // #4F49C6 shapes
    static let indigoLight   = SalisColors.indigo300    // #7570DB avatars and shapes

    static let text          = Color.white               // #FFFFFF titles and icons
    static let textSecondary = SalisColors.indigo100    // #D6D4F8 secondary text
    static let textHint      = SalisColors.indigo200    // #A6A2EC hints
    static let textOnCard    = SalisColors.indigo50     // #EEEDFD text on cards

    static let iconButtonFill = Color.white.opacity(SalisIcon.buttonBackgroundOpacity)
    static let dim = Color(red: 0x06 / 255, green: 0x04 / 255, blue: 0x1F / 255).opacity(0.55)

    // Taboo word card colors from the design (not in Assets yet)
    static let wordCard      = Color(red: 0xF8 / 255, green: 0xC2 / 255, blue: 0xB2 / 255) // #F8C2B2 bottom of the word card
    static let peach         = Color(red: 0xFF / 255, green: 0xE3 / 255, blue: 0xD9 / 255) // #FFE3D9 chosen player
    static let chipBorder    = Color(red: 0xFF / 255, green: 0xD3 / 255, blue: 0xC4 / 255) // #FFD3C4 forbidden word border
    // #A50010 "لا تقول:" — darker than the design's #D70015 so it passes contrast on the card (5.0 : 1, was 3.4)
    static let forbidden     = Color(red: 0xA5 / 255, green: 0x00 / 255, blue: 0x10 / 255)
    static let panelDeep     = Color(red: 0x13 / 255, green: 0x0F / 255, blue: 0x52 / 255) // #130F52 result screen panel

    // MARK: - Fonts (SalisFont, follows Dynamic Type)

    static let largeTitle = SalisFont.largeTitle
    static let title      = SalisFont.title
    static let subtitle   = SalisFont.subtitle
    static let body       = SalisFont.body
    static let secondary  = SalisFont.secondary
    static let caption    = SalisFont.caption
    static let buttonFont = SalisFont.button

    // MARK: - Spacing and sizes (SalisSpacing, SalisSize)

    static let padding = SalisSpacing.cardPadding       // 16
    static let gutter  = SalisSpacing.gutter            // 12
    static let margin  = SalisSpacing.screenMargin      // 20

    static let mainButtonHeight      = SalisSize.primaryButtonHeight    // 56
    static let secondaryButtonHeight = SalisSize.secondaryButtonHeight  // 44
    static let iconButtonSize        = SalisSize.iconButton             // 40
    static let minTouchSize          = SalisSize.minTouchTarget         // 44

    // MARK: - Borders and corners (SalisBorder, SalisRadius)

    static let borderWidth         = SalisBorder.regular   // 1
    static let selectedBorderWidth = SalisBorder.selected  // 2

    static let radiusNumber = SalisRadius.badge   // 8
    static let radiusButton = SalisRadius.button  // 12
    static let radiusCard   = SalisRadius.card    // 16
    static let radiusSheet  = SalisRadius.sheet   // 24

    // MARK: - Icons (SalisIcon)

    static let iconSize      = SalisIcon.regular  // 20
    static let closeIconSize = SalisIcon.close    // 16
}


/// Buttons in the group games: dim a little when pressed, and a light tap (haptics).
/// Team rule: a point = .success, "heads up" = .warning, a choice = .selection, any other button = light tap.
struct GroupTapStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // The whole button can be tapped, not just its text (outlined buttons have no fill)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}


// MARK: - Countdown haptics (team rule)

/// Last 5 seconds: one strong tap each second (٥، ٤، ٣، ٢، ١).
/// Time up: a long buzz (strong taps close together for about a second).
struct CountdownHaptics: ViewModifier {
    let secondsLeft: Int

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: secondsLeft) { _, new in
                (1...5).contains(new)
            }
            .onChange(of: secondsLeft) { _, new in
                if new == 0 { GroupHaptics.timeUp() }
            }
    }
}

enum GroupHaptics {
    /// A long buzz that says "time is up".
    @MainActor static func timeUp() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        Task { @MainActor in
            for _ in 0..<8 {
                generator.impactOccurred(intensity: 1)
                try? await Task.sleep(for: .milliseconds(110))
            }
        }
    }
}

extension View {
    func countdownHaptics(secondsLeft: Int) -> some View {
        modifier(CountdownHaptics(secondsLeft: secondsLeft))
    }
}
