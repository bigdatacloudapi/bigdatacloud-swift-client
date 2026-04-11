import Foundation
import CoreLocation

/// Internal location manager that requests fine location first,
/// falls back to coarse only if fine is denied.
@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        // Always request best accuracy first
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// Requests the user's location, preferring fine GPS accuracy.
    /// Returns nil if the user denies all location access.
    func requestLocation() async -> CLLocation? {
        return await withCheckedContinuation { continuation in
            self.continuation = continuation

            switch manager.authorizationStatus {
            case .notDetermined:
                // Request fine (whenInUse) first — the OS will downgrade to
                // coarse automatically on reduced-accuracy devices
                manager.requestWhenInUseAuthorization()
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                // User has denied all location — nil triggers IP-based fallback
                continuation.resume(returning: nil)
                self.continuation = nil
            @unknown default:
                continuation.resume(returning: nil)
                self.continuation = nil
            }
        }
    }

    /// Returns the accuracy level for a given location,
    /// based on the horizontal accuracy reported by CoreLocation.
    static func accuracyLevel(for location: CLLocation) -> AccuracyLevel {
        // < 100m = fine GPS, >= 100m = coarse (cell/wifi)
        return location.horizontalAccuracy < 100 ? .fine : .coarse
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            continuation?.resume(returning: locations.last)
            continuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            // Location failed — nil triggers IP-based fallback
            continuation?.resume(returning: nil)
            continuation = nil
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                continuation?.resume(returning: nil)
                continuation = nil
            default:
                break
            }
        }
    }
}
