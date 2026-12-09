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
    private var activeRequestId: Int?
    private var nextRequestId = 0
    private var timeoutTask: Task<Void, Never>?
    
    /// Maximum age for a location fix (10 seconds).
    private static let maxLocationAge: TimeInterval = 10.0
    /// Timeout for location requests (30 seconds, starts after authorization).
    private static let requestTimeout: TimeInterval = 30.0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    /// Requests the user's location, requesting a fresh fix and rejecting any older than 10 seconds.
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
        nextRequestId += 1
        activeRequestId = nextRequestId
        continuation = requestQueue.removeFirst()

        switch manager.authorizationStatus {
        case .notDetermined:
            // Don't start timeout yet - wait for authorization response
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            startLocationRequestWithTimeout()
        case .denied, .restricted:
            resumeCurrent(with: nil)
        @unknown default:
            resumeCurrent(with: nil)
        }
    }
    
    private func startLocationRequestWithTimeout() {
        guard let requestId = activeRequestId else { return }
        
        // Start timeout only after authorization is determined
        timeoutTask?.cancel()
        timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.requestTimeout * 1_000_000_000))
            guard let self = self, self.activeRequestId == requestId, self.isRequesting else { return }
            // Cancel the pending CLLocationManager request to prevent late callbacks
            self.manager.stopUpdatingLocation()
            self.resumeCurrent(with: nil)
        }
        
        manager.requestLocation()
    }
    
    private func resumeCurrent(with location: CLLocation?) {
        guard isRequesting else { return }
        
        // Cancel any pending CLLocationManager request to prevent stale callbacks
        // from resuming the next queued request. This is safe to call even if
        // the request already completed.
        manager.stopUpdatingLocation()
        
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
        activeRequestId = nil
        processNextRequest()
    }

    // MARK: - CLLocationManagerDelegate
    
    // Note: Delegate callbacks check only isRequesting (not activeRequestId) because
    // CoreLocation cannot tag callbacks. We rely on stopUpdatingLocation() in
    // resumeCurrent to cancel the request and prevent late callbacks from reaching
    // the next queued request. The activeRequestId guard only covers the timeout task.

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor [weak self] in
            guard let self = self, self.isRequesting else { return }
            self.resumeCurrent(with: locations.last)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self = self, self.isRequesting else { return }
            self.resumeCurrent(with: nil)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in
            guard let self = self, self.isRequesting else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                self.startLocationRequestWithTimeout()
            case .denied, .restricted:
                self.resumeCurrent(with: nil)
            default:
                break
            }
        }
    }
}
#endif
