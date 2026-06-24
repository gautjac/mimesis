import SwiftUI
import SwiftData

/// A saved pairing, full-size: the glissando diptych, the cartel, and the tools to share the
/// composed diptych image or take the work down. Revisitable from the gallery grid.
struct GalleryDetailView: View {
    let pairing: Pairing
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var shareImage: UIImage?
    @State private var showShare = false
    @State private var confirmDelete = false

    private var photo: UIImage? { UIImage(data: pairing.photoData) }
    private var artwork: UIImage? { pairing.artworkImageData.flatMap(UIImage.init(data:)) }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.wallGradient.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        if let photo {
                            PairDiptych(
                                photo: photo,
                                artwork: artwork,
                                title: pairing.title,
                                artist: pairing.artist
                            )
                            .padding(.horizontal, 4)
                        }

                        CartelLabel(
                            title: pairing.title,
                            attribution: pairing.attribution,
                            movement: pairing.movement,
                            why: pairing.why,
                            pageURL: pairing.artworkPageURL
                        )

                        Text("Accroché le \(pairing.savedAt.formatted(date: .long, time: .omitted))")
                            .font(Theme.body(12))
                            .foregroundStyle(Theme.boneDim.opacity(0.8))

                        actions
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Diptyque")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fini") { dismiss() }.foregroundStyle(Theme.gold)
                }
            }
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $showShare) {
                if let shareImage { ShareSheet(items: [shareImage]) }
            }
            .alert("Décrocher ce diptyque ?", isPresented: $confirmDelete) {
                Button("Décrocher", role: .destructive) { deletePairing() }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Il quittera ta galerie. Ce geste est définitif.")
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button { prepareShare() } label: {
                Label("Partager le diptyque", systemImage: "square.and.arrow.up")
                    .font(Theme.body(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(PrimaryButton())

            Button(role: .destructive) { confirmDelete = true } label: {
                Label("Décrocher", systemImage: "trash")
                    .font(Theme.body(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(SecondaryButton())
            .tint(Theme.gold)
        }
    }

    private func prepareShare() {
        guard let photo else { return }
        shareImage = DiptychImage.make(photo: photo, artwork: artwork, pairing: pairing)
        showShare = true
    }

    private func deletePairing() {
        modelContext.delete(pairing)
        try? modelContext.save()
        dismiss()
    }
}
