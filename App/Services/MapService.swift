import CoreLocation
import Foundation
import MapKit

struct FoundPlace {
    let title: String
    let coordinate: CLLocationCoordinate2D
}

/// Recherche d'adresses et distances à vélo avec Apple Plans.
enum MapService {
    /// Rayon de recherche autour de la zone active. Évite de trouver une rue du même nom ailleurs.
    private static let searchRadius: CLLocationDistance = 15_000
    private static let timeout: UInt64 = 5_000_000_000

    static func find(_ address: String, near centre: CLLocationCoordinate2D) async -> FoundPlace? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = address
        request.region = MKCoordinateRegion(
            center: centre,
            latitudinalMeters: searchRadius * 2,
            longitudinalMeters: searchRadius * 2
        )
        request.resultTypes = [.address, .pointOfInterest]

        let search = MKLocalSearch(request: request)
        let watchdog = Task {
            try await Task.sleep(nanoseconds: timeout)
            search.cancel()
        }
        defer { watchdog.cancel() }

        guard let response = try? await search.start() else { return nil }
        let origin = CLLocation(latitude: centre.latitude, longitude: centre.longitude)
        let match = response.mapItems.first { item in
            guard let location = item.placemark.location else { return false }
            return location.distance(from: origin) <= searchRadius * 1.5
        }
        guard let match else { return nil }
        return FoundPlace(
            title: match.placemark.title ?? match.name ?? address,
            coordinate: match.placemark.coordinate
        )
    }

    /// Distance en km. `estimated` vaut vrai si Plans n'a pas répondu et que la distance
    /// vient de la ligne droite, majorée de 30 %.
    static func distance(
        from start: CLLocationCoordinate2D,
        to end: CLLocationCoordinate2D
    ) async -> (km: Double, estimated: Bool) {
        let straight = CLLocation(latitude: start.latitude, longitude: start.longitude)
            .distance(from: CLLocation(latitude: end.latitude, longitude: end.longitude)) / 1000
        if straight < 0.05 { return (straight, false) }

        for transport in [MKDirectionsTransportType.cycling, .walking] {
            if let km = await route(from: start, to: end, by: transport) {
                return (km, false)
            }
        }
        return (straight * 1.3, true)
    }

    private static func route(
        from start: CLLocationCoordinate2D,
        to end: CLLocationCoordinate2D,
        by transport: MKDirectionsTransportType
    ) async -> Double? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = transport

        let directions = MKDirections(request: request)
        let watchdog = Task {
            try await Task.sleep(nanoseconds: timeout)
            directions.cancel()
        }
        defer { watchdog.cancel() }

        guard let route = try? await directions.calculate().routes.first else { return nil }
        // Plans peut répondre avec un trajet voiture. À Gand, les détours seraient faux pour un vélo.
        if route.transportType.contains(.automobile) { return nil }
        return route.distance / 1000
    }
}
