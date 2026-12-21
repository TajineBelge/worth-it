import SwiftUI

@main
struct WorthItApp: App {
    @StateObject private var store = SettingsStore.shared
    @StateObject private var location = LocationService.shared

    var body: some Scene {
        WindowGroup {
            TabView {
                CalculatorView()
                    .tabItem { Label("Calcul", systemImage: "gauge.with.needle") }
                SettingsView()
                    .tabItem { Label("Réglages", systemImage: "slider.horizontal.3") }
                ShortcutView()
                    .tabItem { Label("Raccourci", systemImage: "hand.tap") }
            }
            .environmentObject(store)
            .environmentObject(location)
        }
    }
}
