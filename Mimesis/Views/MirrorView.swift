import SwiftUI
import SwiftData
import UIKit

/// Le miroir — the heart of Mimésis. Point the camera (or pick a photo) at anything; the
/// curator names the one real artwork it echoes; Mimésis resolves that work's picture from
/// Wikipedia and shows the two side by side, with the cartel and a glissando to compare. Save
/// the pairing to your gallery.
struct MirrorView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var camera = CameraController()
    @State private var phase: Phase = .live
    @State private var showPicker = false
    @State private var showSettings = false

    @State private var captured: UIImage?
    @State private var match: ArtMatch?
    @State private var artworkImage: UIImage?
    @State private var artworkImageURL: String?
    @State private var artworkPageURL: String?
    @State private var saved = false
    @State private var errorText: String?

    private let vision = MimesisVision()
    private let resolver = WikiResolver()

    enum Phase: Equatable {
        case live          // camera preview, ready to shoot
        case reading       // sent to the curator, awaiting the verdict
        case revealed      // photo + matched artwork shown
    }

    var body: some View {
        ZStack {
            Theme.wallGradient.ignoresSafeArea()
            switch phase {
            case .live:     liveLayer
            case .reading:  readingLayer
            case .revealed: revealedLayer
            }
        }
        .task { await camera.prepare() }
        .onDisappear { camera.stop() }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { image in
                Task { await examine(ImageWork.upright(image)) }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .alert("Hmm…", isPresented: .init(
            get: { errorText != nil },
            set: { if !$0 { errorText = nil } }
        )) {
            Button("D'accord", role: .cancel) { errorText = nil }
        } message: {
            Text(errorText ?? "")
        }
    }

    // MARK: Live camera

    private var liveLayer: some View {
        ZStack {
            switch camera.status {
            case .ready:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()
                    .overlay(viewfinderVignette)
            case .denied:
                permissionPrompt(
                    icon: "camera.metering.none",
                    title: "Le miroir a besoin de la caméra",
                    body: "Autorise la caméra dans Réglages pour viser le monde en direct — ou choisis une photo existante."
                )
            case .failed:
                permissionPrompt(
                    icon: "exclamationmark.triangle",
                    title: "Caméra indisponible",
                    body: "Impossible d'ouvrir la caméra ici (par exemple sur le simulateur). Choisis plutôt une photo."
                )
            case .idle:
                ProgressView().tint(Theme.gold)
            }

            VStack {
                header
                Spacer()
                liveControls
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 28)
        }
    }

    private var header: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 4) {
                Text("Qu'est-ce que ça cite ?")
                    .font(Theme.display(26, weight: .semibold))
                    .foregroundStyle(Theme.bone)
                Text("Vise n'importe quoi. Le monde imite l'art sans le savoir.")
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.boneDim)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)
            .shadow(color: .black.opacity(0.6), radius: 6)

            HStack {
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Theme.bone)
                        .padding(10)
                        .background(Circle().fill(Theme.surface.opacity(0.7)))
                }
            }
            .padding(.top, 4)
        }
    }

    private var liveControls: some View {
        HStack(spacing: 40) {
            roundButton(system: "photo.on.rectangle.angled", size: 54) { showPicker = true }

            Button {
                Task { await shoot() }
            } label: {
                ZStack {
                    Circle().fill(Theme.bone).frame(width: 74, height: 74)
                    Circle().strokeBorder(Theme.gold, lineWidth: 4).frame(width: 84, height: 84)
                    Image(systemName: "viewfinder")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                }
            }
            .disabled(camera.status != .ready)
            .opacity(camera.status == .ready ? 1 : 0.4)

            // Balance the row (invisible spacer matching the library button width).
            Color.clear.frame(width: 54, height: 54).accessibilityHidden(true)
        }
    }

    private var viewfinderVignette: some View {
        RadialGradient(
            colors: [.clear, Theme.wall.opacity(0.5)],
            center: .center, startRadius: 120, endRadius: 460
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Reading

    private var readingLayer: some View {
        ZStack {
            if let captured {
                Image(uiImage: captured)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .overlay(Theme.wall.opacity(0.62))
                    .blur(radius: 2)
            }
            VStack(spacing: 18) {
                ShimmerLoupe()
                Text("Le conservateur regarde…")
                    .font(Theme.display(22, weight: .medium))
                    .foregroundStyle(Theme.bone)
                Text("On cherche l'œuvre que ceci rappelle.")
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.boneDim)
            }
            .padding(28)
        }
    }

    // MARK: Revealed

    private var revealedLayer: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let captured, let match {
                    PairDiptych(
                        photo: captured,
                        artwork: artworkImage,
                        title: match.title,
                        artist: match.artist
                    )
                    .padding(.horizontal, 4)

                    CartelLabel(
                        title: match.title,
                        attribution: match.attribution,
                        movement: match.movement,
                        why: match.why,
                        pageURL: artworkPageURL.flatMap(URL.init(string:))
                    )

                    actions
                }
            }
            .padding(20)
            .padding(.top, 8)
        }
        .background(Theme.wallGradient.ignoresSafeArea())
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if saved {
                Label("Dans ta galerie", systemImage: "checkmark.seal.fill")
                    .font(Theme.body(15, weight: .semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            } else {
                Button { save() } label: {
                    Label("Accrocher dans la galerie", systemImage: "plus.rectangle.on.rectangle")
                        .font(Theme.body(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(PrimaryButton())
            }

            Button { reset() } label: {
                Label("Viser autre chose", systemImage: "arrow.counterclockwise")
                    .font(Theme.body(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(SecondaryButton())
        }
    }

    // MARK: Reusable bits

    private func roundButton(system: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.surface.opacity(0.85)).frame(width: size, height: size)
                Circle().strokeBorder(Theme.hairline, lineWidth: 1).frame(width: size, height: size)
                Image(systemName: system)
                    .font(.system(size: size * 0.4, weight: .medium))
                    .foregroundStyle(Theme.bone)
            }
        }
    }

    private func permissionPrompt(icon: String, title: String, body: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(Theme.gold)
            Text(title)
                .font(Theme.display(22, weight: .medium))
                .foregroundStyle(Theme.bone)
                .multilineTextAlignment(.center)
            Text(body)
                .font(Theme.body(15))
                .foregroundStyle(Theme.boneDim)
                .multilineTextAlignment(.center)
            Button { showPicker = true } label: {
                Label("Choisir une photo", systemImage: "photo")
                    .font(Theme.body(15, weight: .semibold))
                    .padding(.horizontal, 22).padding(.vertical, 12)
            }
            .buttonStyle(PrimaryButton())
            .padding(.top, 4)
        }
        .padding(32)
    }

    // MARK: Flow

    private func shoot() async {
        do {
            let image = try await camera.capture()
            camera.stop()
            await examine(image)
        } catch {
            errorText = "La photo n'a pas pu être prise. Réessaie."
        }
    }

    /// Send an upright image to the curator, then resolve the artwork's picture.
    private func examine(_ image: UIImage) async {
        let upright = ImageWork.upright(image)
        captured = upright
        match = nil
        artworkImage = nil
        artworkImageURL = nil
        artworkPageURL = nil
        saved = false
        withAnimation { phase = .reading }

        let scaled = ImageWork.downscaled(upright)
        guard let jpeg = ImageWork.jpeg(scaled) else {
            errorText = VisionError.badImage.errorDescription
            withAnimation { phase = .live }
            return
        }

        do {
            let found = try await vision.match(jpeg: jpeg, lang: AppLang.current)
            match = found

            // Resolve the artwork's image honestly from Wikipedia (best-effort).
            if let hit = await resolver.resolve(found, lang: AppLang.current) {
                artworkPageURL = hit.pageURL?.absoluteString
                if let url = hit.imageURL {
                    artworkImageURL = url.absoluteString
                    artworkImage = await loadImage(url)
                }
            }

            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { phase = .revealed }
        } catch {
            errorText = (error as? VisionError)?.errorDescription ?? error.localizedDescription
            withAnimation { phase = .live }
            camera.start()
        }
    }

    private func loadImage(_ url: URL) async -> UIImage? {
        var request = URLRequest(url: url)
        request.setValue("Mimesis/1.0 (Atelier; iOS app)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 25
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
            return UIImage(data: data)
        } catch {
            Log.media.error("Artwork image download failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func save() {
        guard let captured, let match else { return }
        guard let photoData = ImageWork.jpeg(ImageWork.downscaled(captured, maxEdge: 1280)) else {
            errorText = "Impossible d'enregistrer cette trouvaille."
            return
        }
        let artworkData = artworkImage.flatMap { ImageWork.jpeg($0, quality: 0.85) }
        let pairing = Pairing(
            photoData: photoData,
            title: match.title,
            artist: match.artist,
            year: match.year,
            movement: match.movement,
            why: match.why,
            artworkImageURLString: artworkImageURL,
            artworkImageData: artworkData,
            artworkPageURLString: artworkPageURL
        )
        modelContext.insert(pairing)
        try? modelContext.save()
        withAnimation { saved = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func reset() {
        captured = nil
        match = nil
        artworkImage = nil
        artworkImageURL = nil
        artworkPageURL = nil
        saved = false
        withAnimation { phase = .live }
        camera.start()
    }
}

// MARK: - Reading indicator

/// A loupe (magnifier) that breathes while the curator looks. Still when reduce-motion is on.
private struct ShimmerLoupe: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var on = false
    var body: some View {
        Image(systemName: "magnifyingglass")
            .font(.system(size: 46, weight: .light))
            .foregroundStyle(Theme.gold)
            .opacity(reduceMotion ? 1 : (on ? 1 : 0.4))
            .shadow(color: Theme.gold.opacity(0.4), radius: 14)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { on = true }
            }
    }
}
