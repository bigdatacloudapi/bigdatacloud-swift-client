import Foundation
#if canImport(CoreLocation)
import CoreLocation

/// Internal location manager that requests fine location first.
/// Serialises concurrent location requests to avoid overlapping CLLocationManager calls.
@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?
    private var requestQueue: [CheckedContinuation<CLLocation?, Never>] = []
    private var isRequesting = false
    private var currentRequestId = 0
    private var timeoutTask: Task<Void, Never>?
    
    /// Maximum age for a location fix (10 seconds).
    private static let maxLocationAge: TimeInterval = 10.0
    /// Timeout for location requests (30 seconds).
    private static let requestTimeout: TimeInterval = 30.0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    /// Requests the user's location with maximumAge 0 (fresh fix).
    /// Returns nil if the user denies all location access or if the fix is too old.
    /// Serialises concurrent requests — no overlapping CLLocationManager requests.
    func requestLocation() async -> CLLocation? {
        return await withCheckedContinuation { continuation in
            requestQueue.append(continuation)
            processNextRequest()
        }
    }
    
    private func processNextRequest() {
        guard !isRequesting, !requestQueue.isEmpty else { return }
        
        isRequesting = true
        currentRequestId += 1
        let requestId = currentRequestId
        continuation = requestQueue.removeFirst()
        
        // Start timeout
        timeoutTask?.cancel()
        timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.requestTimeout * 1_000_000_000))
            guard let self = self, self.currentRequestId == requestId, self.isRequesting else { return }
            self.resumeCurrent(with: nil, requestId: requestId)
        }

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            resumeCurrent(with: nil, requestId: requestId)
        @unknown default:
            resumeCurrent(with: nil, requestId: requestId)
        }
    }
    
    private func resumeCurrent(with location: CLLocation?, requestId: Int) {
        guard requestId == currentRequestId, isRequesting else { return }
        
        // Validate location age
        let validLocation: CLLocation?
        if let location = location {
            let age = abs(location.timestamp.timeIntervalSinceNow)
            validLocation = age <= Self.maxLocationAge ? location : nil
        } else {
            validLocation = nil
        }
        
        timeoutTask?.cancel()
        timeoutTask = nil
        continuation?.resume(returning: validLocation)
        continuation = nil
        isRequesting = false
        processNextRequest()
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            self.resumeCurrent(with: locations.last, requestId: self.currentRequestId)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            self.resumeCurrent(with: nil, requestId: self.currentRequestId)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in
            guard let self = self, self.isRequesting else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                self.resumeCurrent(with: nil, requestId: self.currentRequestId)
            default:
                break
            }
        }
    }
}
#endif
