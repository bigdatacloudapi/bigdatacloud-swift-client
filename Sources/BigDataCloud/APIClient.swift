import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Internal HTTP client for BigDataCloud free endpoints.
/// Uses `api.bigdatacloud.net` — no API key required.
actor APIClient {
    
    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    private static let baseURL = "https://api.bigdatacloud.net/data/"
    private let transport: Transport

    internal init(transport: @escaping Transport) {
        self.transport = transport
    }
    
    internal convenience init(session: URLSession = .shared) {
        #if canImport(FoundationNetworking)
        // Linux: use callback-based API
        self.init(transport: { request in
            try await withCheckedThrowingContinuation { continuation in
                let task = session.dataTask(with: request) { data, response, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let data = data, let response = response else {
                        continuation.resume(throwing: URLError(.badServerResponse))
                        return
                    }
                    continuation.resume(returning: (data, response))
                }
                task.resume()
            }
        })
        #else
        // macOS/iOS: use async/await API
        self.init(transport: { request in
            try await session.data(for: request)
        })
        #endif
    }

    func reverseGeocode(
        latitude: Double?,
        longitude: Double?,
        localityLanguage: String
    ) async throws -> ReverseGeocodeResponse {
        var components = URLComponents(string: Self.baseURL + "reverse-geocode-client")!
        var items: [URLQueryItem] = []
        if let lat = latitude, let lng = longitude {
            items.append(URLQueryItem(name: "latitude", value: String(lat)))
            items.append(URLQueryItem(name: "longitude", value: String(lng)))
        }
        items.append(URLQueryItem(name: "localityLanguage", value: localityLanguage))
        components.queryItems = items
        return try await fetch(url: components.url!)
    }
    
    /// Maps HTTP status code and response data to errors.
    /// - Throws: `BigDataCloudError.fairUseViolation` for 402, `BigDataCloudError.httpError` for other non-2xx codes.
    internal static func mapStatus(statusCode: Int, data: Data) throws {
        if statusCode == 402 {
            throw BigDataCloudError.fairUseViolation
        }
        
        guard (200..<300).contains(statusCode) else {
            throw BigDataCloudError.httpError(statusCode: statusCode, body: data)
        }
    }

    private func fetch<T: Decodable>(url: URL) async throws -> T {
        let request = URLRequest(url: url, timeoutInterval: 30)
        let (data, response) = try await transport(request)
        
        guard let http = response as? HTTPURLResponse else {
            throw BigDataCloudError.networkError(underlying: URLError(.badServerResponse))
        }
        
        try Self.mapStatus(statusCode: http.statusCode, data: data)
        
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw BigDataCloudError.decodingError(underlying: error)
        }
    }
}
