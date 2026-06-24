import SwiftUI

/// Mimésis's visual identity: a quiet, curatorial gallery. Bone & parchment paper, deep
/// gallery-green and oxblood "walls", a single thin gold accent for the moment of
/// recognition. Type pairs an elegant serif (New York, via `.serif` design) for titles and
/// art-historical labels against a clean sans for UI chrome.
enum Theme {
    // MARK: Palette

    /// The gallery wall — a deep, museum green, never pure black.
    static let wall = Color(red: 0.145, green: 0.200, blue: 0.169)        // #25332B
    /// The oxblood alternate wall, for accents and the share-card mat.
    static let oxblood = Color(red: 0.369, green: 0.118, blue: 0.125)     // #5E1E20
    /// A softer raised surface for cards floating on the wall.
    static let surface = Color(red: 0.180, green: 0.235, blue: 0.204)     // #2E3C34
    /// Bone — the warm paper of mats, labels, and fields.
    static let bone = Color(red: 0.957, green: 0.937, blue: 0.894)        // #F4EFE4
    /// Muted bone for secondary text on dark walls.
    static let boneDim = Color(red: 0.957, green: 0.937, blue: 0.894).opacity(0.66)
    /// Ink — near-black green for text printed on bone.
    static let ink = Color(red: 0.114, green: 0.149, blue: 0.129)         // #1D261F
    /// Soft ink for captions on bone.
    static let inkDim = Color(red: 0.114, green: 0.149, blue: 0.129).opacity(0.62)
    /// The thin gold of recognition — the frame, the accent, the seal.
    static let gold = Color(red: 0.878, green: 0.737, blue: 0.431)        // #E0BC6E
    /// A faint hairline for borders and dividers on dark walls.
    static let hairline = Color(red: 0.957, green: 0.937, blue: 0.894).opacity(0.16)

    /// The gallery-wall gradient behind the whole app — a wall washed by raking light.
    static let wallGradient = LinearGradient(
        colors: [
            Color(red: 0.165, green: 0.224, blue: 0.188),   // lit green
            Color(red: 0.145, green: 0.200, blue: 0.169),   // wall green
            Color(red: 0.106, green: 0.149, blue: 0.125),   // shadowed green
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: Type

    /// Curatorial serif display — for the app name, screen titles, art-work titles.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Clean sans body — for prose, UI labels, controls.
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    // MARK: Metrics

    static let corner: CGFloat = 18
    static let cardCorner: CGFloat = 14
}

/// A reusable card surface for the dark gallery wall — a raised plinth with a hairline.
struct CardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            )
    }
}

extension View {
    func cardSurface() -> some View { modifier(CardSurface()) }
}

// MARK: - Shared button styles

/// The primary action: a gold plate with ink lettering — the museum's brass.
struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.ink)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Theme.gold)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// The quiet secondary action: a hairline outline on the wall.
struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.bone)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
