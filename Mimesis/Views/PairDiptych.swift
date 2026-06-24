import SwiftUI

/// The signature side-by-side: the user's photo and the matched artwork, framed like two
/// works on a gallery wall, with a "glissando" slider that wipes between them so you can feel
/// the echo. When no artwork image resolved, the right frame becomes a tasteful text cartel.
/// Respects reduced motion (no auto-animation; the slider is always user-driven).
struct PairDiptych: View {
    let photo: UIImage
    /// The resolved artwork image, or nil → text-cartel fallback.
    let artwork: UIImage?
    /// For the fallback cartel.
    let title: String
    let artist: String

    /// 0 = fully the photo, 1 = fully the artwork. A wipe, not a crossfade — the seam is the
    /// thin gold line of the museum frame travelling across.
    @State private var glissando: CGFloat = 0.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    // Artwork (or cartel) is the base layer…
                    frame(side: artworkSide, label: "SON ÉCHO")

                    // …the photo is masked to the left portion by the glissando.
                    frame(side: AnyView(photoSide), label: "TON REGARD")
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: max(0, w * glissando))
                        }

                    // The travelling gold seam + handle.
                    seam(x: w * glissando, height: h)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let x = min(max(0, v.location.x), w)
                            glissando = w > 0 ? x / w : 0.5
                        }
                )
            }
            .aspectRatio(1.0, contentMode: .fit)

            // Caption strip telling which side is which at the extremes.
            HStack {
                caption("Ton regard", active: glissando < 0.5)
                Spacer()
                Text("glisse pour comparer")
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.boneDim.opacity(0.7))
                Spacer()
                caption("Son écho", active: glissando >= 0.5)
            }
        }
    }

    // MARK: sides

    private var photoSide: some View {
        Image(uiImage: photo)
            .resizable()
            .scaledToFill()
    }

    private var artworkSide: AnyView {
        if let artwork {
            return AnyView(
                Image(uiImage: artwork)
                    .resizable()
                    .scaledToFill()
            )
        } else {
            return AnyView(textCartel)
        }
    }

    private var textCartel: some View {
        ZStack {
            Theme.bone
            VStack(spacing: 10) {
                Image(systemName: "photo.artframe")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(Theme.oxblood)
                Text("« \(title) »")
                    .font(Theme.display(20, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Text(artist)
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.inkDim)
                    .multilineTextAlignment(.center)
                Text("Image introuvable auprès de Wikipédia — mais l'œuvre, elle, est bien réelle.")
                    .font(Theme.body(11))
                    .foregroundStyle(Theme.inkDim.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }
            .padding(22)
        }
    }

    // MARK: chrome

    private func frame<V: View>(side: V, label: String) -> some View {
        side
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .overlay(
                Rectangle().strokeBorder(Theme.gold.opacity(0.7), lineWidth: 2)
            )
    }

    private func seam(x: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Rectangle()
                .fill(Theme.gold)
                .frame(width: 2)
            Circle()
                .fill(Theme.bone)
                .frame(width: 30, height: 30)
                .overlay(Circle().strokeBorder(Theme.gold, lineWidth: 2))
                .overlay(
                    Image(systemName: "arrow.left.and.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.oxblood)
                )
                .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
        }
        .position(x: x, y: height / 2)
        .allowsHitTesting(false)
    }

    private func caption(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(Theme.body(12, weight: active ? .semibold : .regular))
            .foregroundStyle(active ? Theme.gold : Theme.boneDim)
    }
}
