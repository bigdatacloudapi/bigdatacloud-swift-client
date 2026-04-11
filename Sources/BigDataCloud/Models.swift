import Foundation

// MARK: - Accuracy Level

/// Describes how the location used for geocoding was obtained.
/// Always prefer `.fine` — `.ipBased` is a last-resort fallback only.
public enum AccuracyLevel: String, Sendable {
    /// GPS coordinates were used — highest accuracy.
    case fine = "FINE"
    /// Network or cell-tower coordinates were used — lower accuracy,
    /// but still real device location. Only used when fine location is denied.
    case coarse = "COARSE"
    /// No coordinates available. The server uses the caller's IP address
    /// to estimate location. This is a degraded fallback — not a feature.
    /// Encourage the user to grant location permission for better results.
    case ipBased = "IP_BASED"
}

// MARK: - Reverse Geocode Response

/// Response from the free reverse geocoding endpoint.
public struct ReverseGeocodeResponse: Decodable, Sendable {
    public let city: String
    /// Locality name (e.g. suburb or district).
    public let locality: String
    public let postcode: String
    public let plusCode: String
    public let principalSubdivision: String
    public let principalSubdivisionCode: String
    public let countryName: String
    /// ISO 3166-1 alpha-2 country code.
    public let countryCode: String
    public let continent: String
    public let continentCode: String
    public let isEuropeanUnion: Bool
    public let localityInfo: LocalityInfo

    enum CodingKeys: String, CodingKey {
        case city
        case locality = "localityName"
        case postcode
        case plusCode
        case principalSubdivision
        case principalSubdivisionCode
        case countryName
        case countryCode
        case continent
        case continentCode
        case isEuropeanUnion
        case localityInfo
    }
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
    public let adminLevel: Int
    public let order: Int
}

// MARK: - Roaming Response

/// Response from the am-i-roaming endpoint.
public struct RoamingResponse: Decodable, Sendable {
    /// True when the IP-detected country differs from the SIM's registered country.
    public let isRoaming: Bool?
    /// Country code detected from the caller's IP address.
    public let roamingCountryCode: String?
    public let roamingCountryName: String?
    /// Country code where the SIM is registered.
    public let simRegisteredCountryCode: String?
    public let simRegisteredCountryName: String?
}

// MARK: - Geocode Result

/// A geocoding result together with the accuracy level of the location used.
public struct GeocodeResult: Sendable {
    /// The resolved location data.
    public let response: ReverseGeocodeResponse
    /// How the location was determined.
    public let accuracy: AccuracyLevel
}

// MARK: - Errors

public enum BigDataCloudError: Error, LocalizedError, Sendable {
    case networkError(underlying: Error)
    case httpError(statusCode: Int)
    case decodingError(underlying: Error)
    case locationDenied

    public var errorDescription: String? {
        switch self {
        case .networkError(let e): return "Network error: \(e.localizedDescription)"
        case .httpError(let code): return "API error: HTTP \(code)"
        case .decodingError(let e): return "Decoding error: \(e.localizedDescription)"
        case .locationDenied: return "Location access denied. Using IP-based fallback."
        }
    }
}
