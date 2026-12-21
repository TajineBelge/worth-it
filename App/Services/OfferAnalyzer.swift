import CoreLocation
import Foundation
import WorthItCore

struct OfferResult {
    let score: Score
    let legs: Legs
    /// Arrêts trouvés par Plans, dans l'ordre du trajet.
    let stops: [String]
    /// Remarques sur la fiabilité du calcul, à montrer sous le score.
    let warnings: [String]
}

enum OfferError: Error, CustomLocalizedStringResourceConvertible, LocalizedError {
    case unreadable
    case addOnNotSupported
    case addressesNotFound(count: Int, expected: Int)
    case unknownAddress(String)
    case homeMissing

    var message: String {
        switch self {
        case .unreadable:
            return "Capture illisible."
        case .addOnNotSupported:
            return "Commande ajoutée en route : Worth It ne sait pas encore la noter."
        case .addressesNotFound(let count, let expected):
            return "Adresses lues : \(count) sur \(expected). Remonte le panneau et recommence. Ouvre Worth It, onglet Raccourci, pour voir le texte lu."
        case .unknownAddress(let address):
            return "Plans ne trouve pas « \(address) » près de ta zone."
        case .homeMissing:
            return "Ajoute ton adresse dans Worth It, onglet Réglages."
        }
    }

    var localizedStringResource: LocalizedStringResource { "\(message)" }
    var errorDescription: String? { message }
}

/// Dernier texte lu. Gardé en mémoire seulement : il disparaît quand l'app se ferme.
@MainActor
final class LastReading: ObservableObject {
    static let shared = LastReading()

    @Published private(set) var lines: [String] = []
    @Published private(set) var addresses: [String] = []

    private init() {}

    func update(lines: [String], addresses: [String]) {
        self.lines = lines
        self.addresses = addresses
    }

    func clear() {
        lines = []
        addresses = []
    }
}

@MainActor
enum OfferAnalyzer {
    static func analyze(image: Data, lastRide: Bool) async throws -> OfferResult {
        guard let lines = try? await TextReader.lines(in: image), !lines.isEmpty else {
            throw OfferError.unreadable
        }
        let offer = OfferParser.parse(lines)
        LastReading.shared.update(lines: lines, addresses: offer.addresses)
        if offer.isAddOn { throw OfferError.addOnNotSupported }
        guard offer.isComplete else {
            throw OfferError.addressesNotFound(count: offer.addresses.count, expected: offer.expectedStops)
        }
        let stops = Array(offer.addresses.prefix(offer.expectedStops))
        return try await analyze(stops: stops, price: offer.price, lastRide: lastRide)
    }

    /// `stops` contient au moins le resto puis le client. `price` vaut `nil` pour le prix des réglages.
    static func analyze(stops: [String], price: Double?, lastRide: Bool) async throws -> OfferResult {
        let store = SettingsStore.shared
        let zone = store.zone.coordinate
        if lastRide && store.home == nil { throw OfferError.homeMissing }

        async let positionSearch = LocationService.shared.current()
        let searches = stops.map { address in
            Task { await MapService.find(address, near: zone) }
        }
        var places: [FoundPlace] = []
        for (address, search) in zip(stops, searches) {
            guard let place = await search.value else { throw OfferError.unknownAddress(address) }
            places.append(place)
        }

        var warnings: [String] = []
        let position = await positionSearch
        if position == nil {
            warnings.append("Position inconnue : départ compté depuis ta zone active.")
        }
        let start = position ?? zone
        let destination = lastRide ? (store.home?.coordinate ?? zone) : zone

        // Départ, resto, client(s), retour : un trajet entre chaque point.
        let points = [start] + places.map(\.coordinate) + [destination]
        let routes = zip(points, points.dropFirst()).map { from, to in
            Task { await MapService.distance(from: from, to: to) }
        }
        var trips: [(km: Double, estimated: Bool)] = []
        for route in routes { trips.append(await route.value) }

        var directHome: Double?
        var estimated = trips.contains { $0.estimated }
        if lastRide {
            let direct = await MapService.distance(from: start, to: destination)
            directHome = direct.km
            estimated = estimated || direct.estimated
        }
        if estimated {
            warnings.append("Plans n'a pas répondu partout : distance estimée.")
        }

        let legs = Legs(
            toRestaurant: trips[0].km,
            toCustomer: trips.dropFirst().dropLast().reduce(0) { $0 + $1.km },
            back: trips[trips.count - 1].km,
            directHome: directHome
        )
        return OfferResult(
            score: ScoreEngine.evaluate(legs, settings: store.score, price: price),
            legs: legs,
            stops: places.map(\.title),
            warnings: warnings
        )
    }
}
