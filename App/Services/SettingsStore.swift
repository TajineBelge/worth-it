import CoreLocation
import Foundation
import WorthItCore

/// Un lieu enregistré par l'utilisateur, avec sa position sur la carte.
struct SavedPlace: Codable, Equatable {
    var address: String
    var latitude: Double
    var longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    static let ghentCentre = SavedPlace(
        address: "Korenmarkt, 9000 Gent",
        latitude: 51.0546,
        longitude: 3.7219
    )
}

/// Réglages gardés sur le téléphone uniquement.
@MainActor
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    @Published var score: ScoreSettings { didSet { save(score, key: Key.score) } }
    @Published var home: SavedPlace? { didSet { save(home, key: Key.home) } }
    @Published var zone: SavedPlace { didSet { save(zone, key: Key.zone) } }

    private enum Key {
        static let score = "score"
        static let home = "home"
        static let zone = "zone"
    }

    private let defaults = UserDefaults.standard

    private init() {
        score = Self.load(ScoreSettings.self, key: Key.score) ?? ScoreSettings()
        home = Self.load(SavedPlace.self, key: Key.home)
        zone = Self.load(SavedPlace.self, key: Key.zone) ?? .ghentCentre
    }

    private func save<Value: Encodable>(_ value: Value?, key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }

    private static func load<Value: Decodable>(_ type: Value.Type, key: String) -> Value? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
