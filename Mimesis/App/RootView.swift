import SwiftUI

/// The app shell: a two-tab bar — Le miroir (capture & match) and La galerie (collection) —
/// styled for the gallery palette. Shows onboarding once on first launch. Réglages lives as a
/// toolbar button inside each tab so the chrome stays quiet.
struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @State private var tab: Tab = .mirror

    enum Tab: Hashable { case mirror, gallery }

    init() {
        // Tint the tab bar for the gallery theme.
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.surface)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        if hasOnboarded {
            TabView(selection: $tab) {
                MirrorView()
                    .tag(Tab.mirror)
                    .tabItem { Label("Le miroir", systemImage: "viewfinder") }

                GalleryView()
                    .tag(Tab.gallery)
                    .tabItem { Label("La galerie", systemImage: "rectangle.grid.2x2") }
            }
            .tint(Theme.gold)
        } else {
            OnboardingView { hasOnboarded = true }
                .transition(.opacity)
        }
    }
}
