import SwiftUI
import SwiftData

@main
struct MimesisApp: App {
    private let container = GalleryStore.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)   // the gallery is lit low, walls deep
                .tint(Theme.gold)
        }
        .modelContainer(container)
    }
}
