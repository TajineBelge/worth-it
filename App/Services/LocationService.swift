import CoreLocation
import Foundation

@MainActor
final class LocationService: NSObject, ObservableObject {
    static let shared = LocationService()

    @Published private(set) var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()
    private var waiting: CheckedContinuation<CLLocationCoordinate2D?, Never>?
    private var timeout: Task<Void, Never>?

    private override init() {
        super.init()
        status = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// iOS demande d'abord « Lorsque l'app est active », puis « Toujours » au deuxième appel.
    /// « Toujours » est nécessaire : l'analyse tourne pendant que Deliveroo est à l'écran.
    func askPermission() {
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse: manager.requestAlwaysAuthorization()
        default: break
        }
    }

    /// Position actuelle, ou `nil` si iOS ne la donne pas en 4 secondes.
    func current() async -> CLLocationCoordinate2D? {
        guard [.authorizedAlways, .authorizedWhenInUse].contains(manager.authorizationStatus) else {
            return nil
        }
        if let recent = lastKnown(maxAge: 20) { return recent }

        finish(with: nil)
        return await withCheckedContinuation { continuation in
            waiting = continuation
            timeout = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                guard !Task.isCancelled else { return }
                self?.finish(with: self?.lastKnown(maxAge: 300))
            }
            manager.requestLocation()
        }
    }

    private func lastKnown(maxAge: TimeInterval) -> CLLocationCoordinate2D? {
        guard let last = manager.location, -last.timestamp.timeIntervalSinceNow < maxAge else {
            return nil
        }
        return last.coordinate
    }

    private func finish(with coordinate: CLLocationCoordinate2D?) {
        timeout?.cancel()
        timeout = nil
        waiting?.resume(returning: coordinate)
        waiting = nil
    }
}

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let coordinate = locations.last?.coordinate
        Task { @MainActor in self.finish(with: coordinate) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(with: self.lastKnown(maxAge: 300)) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in self.status = newStatus }
    }
}
