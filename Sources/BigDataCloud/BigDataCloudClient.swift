import Foundation
#if canImport(CoreLocation)
import CoreLocation
#endif

/// Official Swift client for BigDataCloud free APIs.
///
/// No API key required. Uses `api.bigdatacloud.net`.
///
/// They resolve the current device's real-time GPS location only.
/// See the [Fair Use Policy](https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api).
///
/// ## Usage
/// ```swift
/// let client = BigDataCloudClient()
///
/// // Resolves location automatically — GPS preferred, IP fallback if denied
/// let result = try await client.reverseGeocode()
/// print(result.response.city, result.response.lookupSource)
/// ```
@MainActor
public final class BigDataCloudClient {

    private let api: APIClient
    #if canImport(CoreLocation)
    private let locationManager: LocationManager
    #endif
    private let localityLanguage: String

    /// Creates a new client.
    /// - Parameter localityLanguage: BCP 47 language code for locality name localisation. Defaults to `"en"`.
    public init(localityLanguage: String = "en") {
        self.api = APIClient()
        #if canImport(CoreLocation)
        self.locationManager = LocationManager()
        #endif
        self.localityLanguage = localityLanguage
    }

    // MARK: - Reverse Geocoding

    /// Resolves the user's current location to a readable place name.
    ///
    /// Requests GPS location, requesting a fresh fix and rejecting any fix older than 10 seconds. If the user denies location access,
    /// falls back to IP-based geocoding — indicated by `lookupSource: .ipGeolocation`
    /// in the returned response.
    ///
    /// > Important: If lookupSource is `.ipGeolocation`, inform the user
    /// > and encourage them to grant location permission for better results.
    /// > Do not present IP-based results as if they were GPS-based.
    ///
    /// - Returns: A ``GeocodeResult`` containing the response.
    public func reverseGeocode() async throws -> GeocodeResult {
        #if canImport(CoreLocation)
        let location = await locationManager.requestLocation()

        if let location {
            let response = try await api.reverseGeocode(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                localityLanguage: localityLanguage
            )
            return GeocodeResult(response: response)
        } else {
            // User denied all location access — IP-based fallback only
            let response = try await api.reverseGeocode(
                latitude: nil,
                longitude: nil,
                localityLanguage: localityLanguage
            )
            return GeocodeResult(response: response)
        }
        #else
        // No CoreLocation on this platform — IP-based only
        let response = try await api.reverseGeocode(
            latitude: nil,
            longitude: nil,
            localityLanguage: localityLanguage
        )
        return GeocodeResult(response: response)
        #endif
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
    // - Request a fresh fix and reject stale coordinates (older than 10 seconds).
    //
    // Violations may result in a temporary IP-level ban (HTTP 402). You can request a review via the contact page.
    // If your use case doesn't fit (e.g. server-side use or you have coordinates from another source),
    // use the server-side reverse geocoding API instead — it includes 50,000 free queries/month:
    // https://www.bigdatacloud.com/docs/sdks
}
