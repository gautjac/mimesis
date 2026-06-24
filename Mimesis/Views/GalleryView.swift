import SwiftUI
import SwiftData

/// La galerie — a grid of your photo↔artwork pairings, hung like a salon wall. Tap a pair to
/// revisit it full-size; from there you can compare, share, or take it down. Empty until you
/// hang your first find.
struct GalleryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Pairing.savedAt, order: .reverse) private var pairings: [Pairing]
    @State private var showSettings = false
    @State private var selected: Pairing?

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.wallGradient.ignoresSafeArea()
                if pairings.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(pairings) { pairing in
                                Button { selected = pairing } label: {
                                    GalleryTile(pairing: pairing)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) { delete(pairing) } label: {
                                        Label("Décrocher", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("La galerie")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape").foregroundStyle(Theme.gold)
                    }
                }
            }
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(item: $selected) { pairing in
                GalleryDetailView(pairing: pairing)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.grid.2x2")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(Theme.gold.opacity(0.8))
            Text("La galerie est nue")
                .font(Theme.display(26, weight: .semibold))
                .foregroundStyle(Theme.bone)
            Text("Vise quelque chose dans Le miroir, trouve l'œuvre qu'il rappelle, et accroche-la ici. Tes diptyques t'attendront.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.boneDim)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.horizontal, 40)
        }
        .padding(32)
    }

    private func delete(_ pairing: Pairing) {
        modelContext.delete(pairing)
        try? modelContext.save()
    }
}

/// One tile in the salon grid: the user's photo above the artwork (or a small text cartel),
/// with the work's title beneath — two little framed works stacked.
private struct GalleryTile: View {
    let pairing: Pairing

    private var photo: UIImage? { UIImage(data: pairing.photoData) }
    private var artwork: UIImage? { pairing.artworkImageData.flatMap(UIImage.init(data:)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                tileFrame(image: photo, fallback: nil)
                tileFrame(image: artwork, fallback: pairing.title)
            }
            .frame(height: 110)

            Text("« \(pairing.title) »")
                .font(Theme.display(15, weight: .medium))
                .foregroundStyle(Theme.gold)
                .lineLimit(1)
            Text(pairing.attribution)
                .font(Theme.body(12))
                .foregroundStyle(Theme.boneDim)
                .lineLimit(1)
        }
        .padding(10)
        .cardSurface()
    }

    @ViewBuilder
    private func tileFrame(image: UIImage?, fallback: String?) -> some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Theme.bone
                VStack(spacing: 2) {
                    Image(systemName: "photo.artframe")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.oxblood)
                    if let fallback {
                        Text(fallback)
                            .font(Theme.body(8, weight: .medium))
                            .foregroundStyle(Theme.inkDim)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 4)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .overlay(Rectangle().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1.5))
    }
}
