import SwiftUI

/// A light, skippable onboarding: three curatorial pages explaining the concept, ending with
/// a place to paste the Anthropic key (or skip to settings later). Respects reduced motion.
struct OnboardingView: View {
    var onFinish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    @State private var apiKeyField = ""

    private let pages: [(symbol: String, title: String, body: String)] = [
        ("viewfinder",
         "Le monde te cite",
         "Ton comptoir en désordre est une nature morte de Chardin. L'arrêt d'autobus, un Hopper. Mimésis trouve l'unique œuvre de l'histoire de l'art dont ta photo est l'écho secret."),
        ("rectangle.split.2x1",
         "Côte à côte",
         "Vise quelque chose — n'importe quoi — et Mimésis place ta photo à côté de l'œuvre qu'elle rappelle, avec le titre, l'artiste, l'époque, et la phrase qui explique l'écho."),
        ("rectangle.grid.2x2",
         "Ta galerie",
         "Garde tes trouvailles. Chaque diptyque — ton regard et son écho — rejoint ta galerie, à revisiter et à partager. Un musée de hasards bien vus."),
    ]

    var body: some View {
        ZStack {
            Theme.wallGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                if page < pages.count {
                    storyPage(pages[page])
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .trailing)))
                        .id(page)
                } else {
                    keyPage
                        .transition(.opacity)
                }
                Spacer()
                controls
            }
            .padding(28)
        }
    }

    private func storyPage(_ p: (symbol: String, title: String, body: String)) -> some View {
        VStack(spacing: 24) {
            Image(systemName: p.symbol)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.gold)
                .shadow(color: Theme.gold.opacity(0.3), radius: 16)
            Text(p.title)
                .font(Theme.display(32, weight: .semibold))
                .foregroundStyle(Theme.bone)
                .multilineTextAlignment(.center)
            Text(p.body)
                .font(Theme.body(17))
                .foregroundStyle(Theme.boneDim)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)
        }
    }

    private var keyPage: some View {
        VStack(spacing: 18) {
            Image(systemName: "key.fill")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Theme.gold)
            Text("Une dernière chose")
                .font(Theme.display(28, weight: .semibold))
                .foregroundStyle(Theme.bone)
            Text("Mimésis utilise ta propre clé Anthropic pour reconnaître les œuvres. Colle-la ici (ou plus tard dans les Réglages). Elle reste sur ton appareil, dans le trousseau.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.boneDim)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            SecureField("sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .padding(13)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.bone))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.gold.opacity(0.5), lineWidth: 1))
            Text("On peut commencer sans clé et l'ajouter plus tard.")
                .font(Theme.body(12))
                .foregroundStyle(Theme.boneDim.opacity(0.8))
        }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(0...pages.count, id: \.self) { i in
                    Circle()
                        .fill(i == page ? Theme.gold : Theme.boneDim.opacity(0.4))
                        .frame(width: 7, height: 7)
                }
            }

            Button {
                advance()
            } label: {
                Text(page < pages.count ? "Suivant" : "Entrer dans la galerie")
                    .font(Theme.body(16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
            }
            .buttonStyle(PrimaryButton())

            if page < pages.count {
                Button("Passer") { jumpToKey() }
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.boneDim)
            }
        }
    }

    private func advance() {
        if page < pages.count {
            if reduceMotion { page += 1 }
            else { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { page += 1 } }
        } else {
            finish()
        }
    }

    private func jumpToKey() {
        if reduceMotion { page = pages.count }
        else { withAnimation { page = pages.count } }
    }

    private func finish() {
        let trimmed = apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { Keychain.setAPIKey(trimmed) }
        onFinish()
    }
}
