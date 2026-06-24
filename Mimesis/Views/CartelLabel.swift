import SwiftUI

/// The museum wall label (a "cartel"): the matched work's title, attribution, movement, and
/// the one-sentence "why" — set on a card the way a placard sits beside a painting.
struct CartelLabel: View {
    let title: String
    let attribution: String
    let movement: String
    let why: String
    /// Optional "read more" Wikipedia link.
    var pageURL: URL? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("« \(title) »")
                .font(Theme.display(24, weight: .semibold))
                .foregroundStyle(Theme.gold)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Text(attribution)
                    .font(Theme.body(15, weight: .medium))
                    .foregroundStyle(Theme.bone)
                Text("·")
                    .foregroundStyle(Theme.boneDim)
                Text(movement)
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.boneDim)
                    .italic()
            }
            .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(Theme.hairline)

            Text(why)
                .font(Theme.display(17, weight: .regular))
                .italic()
                .foregroundStyle(Theme.bone.opacity(0.92))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            if let pageURL {
                Link(destination: pageURL) {
                    Label("Voir la fiche Wikipédia", systemImage: "arrow.up.right.square")
                        .font(Theme.body(13, weight: .medium))
                        .foregroundStyle(Theme.gold)
                }
                .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }
}
