import Foundation

// MARK: - Lookup Source

/// Describes how the location used for geocoding was obtained.
public enum LookupSource: String, Decodable, Sendable {
    /// Coordinates were provided — highest accuracy.
    case coordinates = "coordinates"
    /// No coordinates available. The server uses the caller's IP address
    /// to estimate location. This is a degraded fallback — not a feature.
    /// Encourage the user to grant location permission for better results.
    case ipGeolocation = "ip geolocation"
}

// MARK: - Reverse Geocode Response

/// Response from the free reverse geocoding endpoint.
public struct ReverseGeocodeResponse: Decodable, Sendable {
    public let latitude: Double?
    public let longitude: Double?
    public let lookupSource: LookupSource
    public let localityLanguageRequested: String?
    public let continent: String
    public let continentCode: String
    public let countryName: String
    /// ISO 3166-1 alpha-2 country code.
    public let countryCode: String
    public let principalSubdivision: String
    public let principalSubdivisionCode: String
    public let city: String
    /// Locality name (e.g. suburb or district).
    public let locality: String
    public let postcode: String?
    public let plusCode: String
    public let localityInfo: LocalityInfo
    
    public let fips: String?
    public let csdCode: String?
}

public struct LocalityInfo: Decodable, Sendable {
    public let administrative: [AdministrativeArea]
    public let informative: [AdministrativeArea]
}

public struct AdministrativeArea: Decodable, Sendable {
    public let name: String
    public let description: String
    public let isoName: String?
    public let isoCode: String?
    public let adminLevel: Int?
    public let order: Int
}

// MARK: - Geocode Result

/// A geocoding result.
public struct GeocodeResult: Sendable {
    /// The resolved location data.
    public let response: ReverseGeocodeResponse
}

// MARK: - Errors

public enum BigDataCloudError: Error, LocalizedError, Sendable {
    case networkError(underlying: Error)
    case httpError(statusCode: Int, body: Data?)
    case decodingError(underlying: Error)
    case locationDenied
    case fairUseViolation

    public var errorDescription: String? {
        switch self {
        case .networkError(let e): return "Network error: \(e.localizedDescription)"
        case .httpError(let code, _): return "API error: HTTP \(code)"
        case .decodingError(let e): return "Decoding error: \(e.localizedDescription)"
        case .locationDenied: return "Location access denied. Using IP-based fallback."
        case .fairUseViolation: return "Fair use violation (HTTP 402). Your IP may be temporarily banned. See https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api"
        }
    }
}
