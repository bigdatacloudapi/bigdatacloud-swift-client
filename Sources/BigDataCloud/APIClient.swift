import Foundation

/// Internal HTTP client for BigDataCloud free endpoints.
/// Uses `api.bigdatacloud.net` — no API key required.
actor APIClient {

    private static let baseURL = "https://api.bigdatacloud.net/data/"
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func reverseGeocode(
        latitude: Double?,
        longitude: Double?,
        localityLanguage: String
    ) async throws -> ReverseGeocodeResponse {
        var components = URLComponents(string: Self.baseURL + "reverse-geocode-client")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "localityLanguage", value: localityLanguage),
        ]
        if let lat = latitude, let lng = longitude {
            items.append(URLQueryItem(name: "latitude", value: String(lat)))
            items.append(URLQueryItem(name: "longitude", value: String(lng)))
        }
        components.queryItems = items
        return try await fetch(url: components.url!)
    }

    func amIRoaming() async throws -> RoamingResponse {
        let url = URL(string: Self.baseURL + "am-i-roaming")!
        return try await fetch(url: url)
    }

    private func fetch<T: Decodable>(url: URL) async throws -> T {
        let request = URLRequest(url: url, timeoutInterval: 30)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw BigDataCloudError.networkError(underlying: URLError(.badServerResponse))
        }
        guard (200..<300).contains(http.statusCode) else {
            throw BigDataCloudError.httpError(statusCode: http.statusCode)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw BigDataCloudError.decodingError(underlying: error)
        }
    }
}
