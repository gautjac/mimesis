import SwiftUI

/// Réglages — where the user pastes their own Anthropic API key (stored in the Keychain),
/// plus a little about-the-app text. The key never leaves the device except as the
/// `x-api-key` header on the vision calls the user explicitly makes. Presented as a sheet
/// from the gallery / mirror toolbar.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKeyField = ""
    @State private var hasStoredKey = Keychain.hasAPIKey
    @State private var savedFlash = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.wallGradient.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        keySection
                        aboutSection
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fini") { dismiss() }
                        .foregroundStyle(Theme.gold)
                }
            }
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    private var keySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Clé API Anthropic")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.bone)
            Text("Mimésis utilise ta propre clé Anthropic pour reconnaître les œuvres. Elle reste sur ton appareil, dans le trousseau — jamais partagée. L'image de l'œuvre, elle, est toujours retrouvée auprès de Wikipédia, jamais inventée.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.boneDim)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            SecureField(hasStoredKey ? "••••••••••••••••" : "sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.bone))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.gold.opacity(0.5), lineWidth: 1))

            HStack(spacing: 12) {
                Button {
                    saveKey()
                } label: {
                    Text(savedFlash ? "Enregistrée ✓" : "Enregistrer")
                        .font(Theme.body(15, weight: .semibold))
                        .padding(.horizontal, 20).padding(.vertical, 11)
                }
                .buttonStyle(PrimaryButton())
                .disabled(apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if hasStoredKey {
                    Button(role: .destructive) {
                        Keychain.deleteAPIKey()
                        apiKeyField = ""
                        hasStoredKey = false
                    } label: {
                        Text("Effacer")
                            .font(Theme.body(15, weight: .semibold))
                            .padding(.horizontal, 18).padding(.vertical, 11)
                    }
                    .buttonStyle(SecondaryButton())
                    .tint(Theme.gold)
                }
            }

            if hasStoredKey {
                Label("Une clé est en place.", systemImage: "key.fill")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.gold)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("À propos")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.bone)
            Text("Mimésis te flatte pour t'apprendre à voir. Vise n'importe quoi, et un conservateur nomme l'unique œuvre de l'histoire de l'art dont ta photo est l'écho — composition, palette, atmosphère — puis la place à côté de la tienne. La mimésis, c'est l'art qui imite le monde ; ici, c'est le monde qui imite l'art, sans le savoir.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.boneDim)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Text("Atelier · Mimésis v1.0")
                .font(Theme.body(12))
                .foregroundStyle(Theme.boneDim.opacity(0.7))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private func saveKey() {
        guard Keychain.setAPIKey(apiKeyField) else { return }
        apiKeyField = ""
        hasStoredKey = Keychain.hasAPIKey
        withAnimation { savedFlash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { savedFlash = false }
        }
    }
}
