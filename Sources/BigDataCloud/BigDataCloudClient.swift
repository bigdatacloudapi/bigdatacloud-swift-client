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

    /// Resolves specific coordinates to a place name.
    ///
    /// Use this when your app already has coordinates from another source.
    /// For automatic location detection, use ``reverseGeocode()`` instead.
    ///
    /// Pass the `accuracy` that matches how the coordinates were obtained,
    /// so callers can correctly label the result to users.
    ///
    /// - Parameters:
    ///   - latitude: Latitude in decimal degrees.
    ///   - longitude: Longitude in decimal degrees.
    ///   - accuracy: How the coordinates were obtained. Defaults to ``AccuracyLevel/fine``.
    /// - Returns: A ``GeocodeResult`` with the provided accuracy level.
    public func reverseGeocode(
        latitude: Double,
        longitude: Double,
        accuracy: AccuracyLevel = .fine
    ) async throws -> GeocodeResult {
        let response = try await api.reverseGeocode(
            latitude: latitude,
            longitude: longitude,
            localityLanguage: localityLanguage
        )
        return GeocodeResult(response: response, accuracy: accuracy)
    }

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
