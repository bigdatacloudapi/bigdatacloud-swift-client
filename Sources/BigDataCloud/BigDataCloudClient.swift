import Foundation
import CoreLocation

/// Official Swift client for BigDataCloud free APIs.
///
/// No API key required. Uses `api.bigdatacloud.net`.
///
/// ## Location strategy
/// 1. **Fine location (GPS)** — requested first. Best accuracy.
/// 2. **Coarse location (network/cell)** — used automatically when GPS accuracy is reduced.
/// 3. **IP-based** — only when the user denies all location access. Clearly indicated
///    via ``AccuracyLevel/ipBased`` in the result. Never use this as a deliberate shortcut.
///
/// ## Usage
/// ```swift
/// let client = BigDataCloudClient()
///
/// // Resolves location automatically — GPS preferred, IP fallback if denied
/// let result = try await client.reverseGeocode()
/// print(result.response.city, result.accuracy)
///
/// // Check if the user is roaming
/// let roaming = try await client.amIRoaming()
/// print(roaming.isRoaming ?? false)
/// ```
@MainActor
public final class BigDataCloudClient {

    private let api: APIClient
    private let locationManager: LocationManager
    private let localityLanguage: String

    /// Creates a new client.
    /// - Parameter localityLanguage: BCP 47 language code for locality name localisation. Defaults to `"en"`.
    public init(localityLanguage: String = "en") {
        self.api = APIClient()
        self.locationManager = LocationManager()
        self.localityLanguage = localityLanguage
    }

    // MARK: - Reverse Geocoding

    /// Resolves the user's current location to a readable place name.
    ///
    /// Requests fine GPS location first. If the user denies location access,
    /// falls back to IP-based geocoding — indicated by ``AccuracyLevel/ipBased``
    /// in the returned ``GeocodeResult``.
    ///
    /// > Important: If accuracy is ``AccuracyLevel/ipBased``, inform the user
    /// > and encourage them to grant location permission for better results.
    /// > Do not present IP-based results as if they were GPS-based.
    ///
    /// - Returns: A ``GeocodeResult`` containing the response and accuracy level.
    public func reverseGeocode() async throws -> GeocodeResult {
        let location = await locationManager.requestLocation()

        if let location {
            let accuracy = LocationManager.accuracyLevel(for: location)
            let response = try await api.reverseGeocode(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                localityLanguage: localityLanguage
            )
            return GeocodeResult(response: response, accuracy: accuracy)
        } else {
            // User denied all location access — IP-based fallback only
            let response = try await api.reverseGeocode(
                latitude: nil,
                longitude: nil,
                localityLanguage: localityLanguage
            )
            return GeocodeResult(response: response, accuracy: .ipBased)
        }
    }

    // MARK: - Fair use — no coordinate override provided intentionally
    //
    // This API is governed by BigDataCloud's Free Client-Side API Fair Use Policy:
    // https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api
    //
    // Key rules:
    // - Client-side use ONLY. Requests must originate from the device whose location is being resolved.
    // - Real-time coordinates ONLY. Only the current, live location of the calling device is permitted.
    //   Pre-stored, cached, or externally-sourced coordinates are NOT allowed.
    // - Coordinates must be obtained with the user's consent via platform geolocation APIs (GPS/WiFi).
    //
    // Violations result in a 402 error and IP ban.
    // If your use case doesn't fit (e.g. you have coordinates from another source),
    // use the server-side reverse geocoding API instead — it includes 50,000 free queries/month:
    // https://www.bigdatacloud.com/docs/sdks

    // MARK: - Roaming Detection

    /// Checks whether the user is currently roaming.
    ///
    /// Compares the IP-detected country with the SIM's registered country.
    /// No location permission required — uses the caller's IP address only.
    ///
    /// - Returns: A ``RoamingResponse`` indicating roaming status and countries.
    public func amIRoaming() async throws -> RoamingResponse {
        return try await api.amIRoaming()
    }
}
