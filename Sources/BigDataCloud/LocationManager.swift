import Foundation
#if canImport(CoreLocation)
import CoreLocation

/// Internal location manager that requests fine location first.
/// Serializes concurrent location requests to avoid overlapping CLLocationManager calls.
@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?
    private var requestQueue: [CheckedContinuation<CLLocation?, Never>] = []
    private var isRequesting = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// Requests the user's location with maximumAge 0 (fresh fix).
    /// Returns nil if the user denies all location access.
    /// Serializes concurrent requests — no overlapping CLLocationManager requests.
    func requestLocation() async -> CLLocation? {
        return await withCheckedContinuation { continuation in
            requestQueue.append(continuation)
            processNextRequest()
        }
    }
    
    private func processNextRequest() {
        guard !isRequesting, !requestQueue.isEmpty else { return }
        
        isRequesting = true
        continuation = requestQueue.removeFirst()

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            resumeCurrent(with: nil)
        @unknown default:
            resumeCurrent(with: nil)
        }
    }
    
    private func resumeCurrent(with location: CLLocation?) {
        continuation?.resume(returning: location)
        continuation = nil
        isRequesting = false
        processNextRequest()
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            resumeCurrent(with: locations.last)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            resumeCurrent(with: nil)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard isRequesting else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                resumeCurrent(with: nil)
            default:
                break
            }
        }
    }
}
#endif
