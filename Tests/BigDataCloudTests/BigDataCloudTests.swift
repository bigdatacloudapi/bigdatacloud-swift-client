import XCTest
@testable import BigDataCloudClient

final class BigDataCloudTests: XCTestCase {
    
    // MARK: - Response Decoding Tests
    
    func testDecodeAdelaideResponse() throws {
        let json = """
        {
            "latitude": -34.9285,
            "longitude": 138.6007,
            "lookupSource": "coordinates",
            "localityLanguageRequested": "en",
            "continent": "Oceania",
            "continentCode": "OC",
            "countryName": "Australia",
            "countryCode": "AU",
            "principalSubdivision": "South Australia",
            "principalSubdivisionCode": "AU-SA",
            "city": "Adelaide",
            "locality": "Adelaide city centre",
            "postcode": "5000",
            "plusCode": "4QQW3JC2+J7",
            "localityInfo": {
                "administrative": [
                    {
                        "name": "Australia",
                        "description": "country",
                        "isoName": "Australia",
                        "isoCode": "AU",
                        "adminLevel": 2,
                        "order": 1
                    },
                    {
                        "name": "South Australia",
                        "description": "state",
                        "isoName": "South Australia",
                        "isoCode": "AU-SA",
                        "adminLevel": 4,
                        "order": 2
                    }
                ],
                "informative": []
            }
        }
        """.data(using: .utf8)!
        
        let response = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: json)
        
        XCTAssertEqual(response.latitude, -34.9285)
        XCTAssertEqual(response.longitude, 138.6007)
        XCTAssertEqual(response.lookupSource, .coordinates)
        XCTAssertEqual(response.city, "Adelaide")
        XCTAssertEqual(response.locality, "Adelaide city centre")
        XCTAssertEqual(response.postcode, "5000")
        XCTAssertEqual(response.countryCode, "AU")
        XCTAssertEqual(response.principalSubdivisionCode, "AU-SA")
        XCTAssertEqual(response.plusCode, "4QQW3JC2+J7")
        XCTAssertEqual(response.localityInfo.administrative.count, 2)
        XCTAssertEqual(response.localityInfo.administrative[0].isoCode, "AU")
        XCTAssertEqual(response.localityInfo.administrative[0].adminLevel, 2)
    }
    
    func testDecodeOceanResponse() throws {
        let json = """
        {
            "latitude": -30.0,
            "longitude": 30.0,
            "lookupSource": "coordinates",
            "localityLanguageRequested": "en",
            "continent": "",
            "continentCode": "",
            "countryName": "",
            "countryCode": "",
            "principalSubdivision": "",
            "principalSubdivisionCode": "",
            "city": "",
            "locality": "",
            "plusCode": "5G2X2XXX+XX",
            "localityInfo": {
                "administrative": [],
                "informative": []
            }
        }
        """.data(using: .utf8)!
        
        let response = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: json)
        
        XCTAssertEqual(response.lookupSource, .coordinates)
        XCTAssertEqual(response.city, "")
        XCTAssertEqual(response.locality, "")
        XCTAssertEqual(response.countryName, "")
        XCTAssertEqual(response.countryCode, "")
        XCTAssertNil(response.postcode)
        XCTAssertEqual(response.localityInfo.administrative.count, 0)
    }
    
    func testDecodeIPGeolocationResponse() throws {
        let json = """
        {
            "latitude": 37.751,
            "longitude": -97.822,
            "lookupSource": "ip geolocation",
            "continent": "North America",
            "continentCode": "NA",
            "countryName": "United States",
            "countryCode": "US",
            "principalSubdivision": "",
            "principalSubdivisionCode": "",
            "city": "",
            "locality": "",
            "plusCode": "86C4PQ2H+00",
            "localityInfo": {
                "administrative": [
                    {
                        "name": "United States",
                        "description": "country",
                        "order": 1
                    }
                ],
                "informative": []
            }
        }
        """.data(using: .utf8)!
        
        let response = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: json)
        
        XCTAssertEqual(response.lookupSource, .ipGeolocation)
        XCTAssertEqual(response.countryCode, "US")
        XCTAssertEqual(response.city, "")
        XCTAssertNil(response.postcode)
        XCTAssertEqual(response.localityInfo.administrative.count, 1)
        XCTAssertNil(response.localityInfo.administrative[0].isoCode)
        XCTAssertNil(response.localityInfo.administrative[0].adminLevel)
    }
    
    func testDecodeResponseWithOptionalFields() throws {
        let json = """
        {
            "latitude": 40.7128,
            "longitude": -74.0060,
            "lookupSource": "coordinates",
            "continent": "North America",
            "continentCode": "NA",
            "countryName": "United States",
            "countryCode": "US",
            "principalSubdivision": "New York",
            "principalSubdivisionCode": "US-NY",
            "city": "New York",
            "locality": "Manhattan",
            "postcode": "10007",
            "plusCode": "87G8P2CJ+P8",
            "fips": "36061",
            "localityInfo": {
                "administrative": [],
                "informative": []
            }
        }
        """.data(using: .utf8)!
        
        let response = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: json)
        
        XCTAssertEqual(response.fips, "36061")
        XCTAssertNil(response.csdCode)
        XCTAssertEqual(response.postcode, "10007")
    }
    
    // MARK: - Error Handling Tests
    
    func testBigDataCloudErrorDescriptions() {
        let networkError = BigDataCloudError.networkError(underlying: URLError(.notConnectedToInternet))
        XCTAssertTrue(networkError.errorDescription?.contains("Network error") ?? false)
        
        let httpError = BigDataCloudError.httpError(statusCode: 400, body: nil)
        XCTAssertEqual(httpError.errorDescription, "API error: HTTP 400")
        
        let fairUseError = BigDataCloudError.fairUseViolation
        XCTAssertTrue(fairUseError.errorDescription?.contains("HTTP 402") ?? false)
        XCTAssertTrue(fairUseError.errorDescription?.contains("fair-use-policy") ?? false)
        
        let locationError = BigDataCloudError.locationDenied
        XCTAssertTrue(locationError.errorDescription?.contains("denied") ?? false)
    }
    
    func testLookupSourceDecoding() throws {
        let coordinatesJson = """
        {"lookupSource": "coordinates"}
        """.data(using: .utf8)!
        
        let ipJson = """
        {"lookupSource": "ip geolocation"}
        """.data(using: .utf8)!
        
        struct TestWrapper: Decodable {
            let lookupSource: LookupSource
        }
        
        let coordsResult = try JSONDecoder().decode(TestWrapper.self, from: coordinatesJson)
        XCTAssertEqual(coordsResult.lookupSource, .coordinates)
        
        let ipResult = try JSONDecoder().decode(TestWrapper.self, from: ipJson)
        XCTAssertEqual(ipResult.lookupSource, .ipGeolocation)
    }
    
    // MARK: - Error Mapping Tests
    
    func testAPIClientStatusMapping402() throws {
        let data = Data()
        
        do {
            try APIClient.mapStatus(statusCode: 402, data: data)
            XCTFail("Expected fairUseViolation error")
        } catch BigDataCloudError.fairUseViolation {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func testAPIClientStatusMapping400() throws {
        let body = """
        {"status":401,"description":"invalid coordinates..."}
        """.data(using: .utf8)!
        
        do {
            try APIClient.mapStatus(statusCode: 400, data: body)
            XCTFail("Expected httpError")
        } catch BigDataCloudError.httpError(let statusCode, let responseBody) {
            XCTAssertEqual(statusCode, 400)
            XCTAssertNotNil(responseBody)
            if let json = try? JSONSerialization.jsonObject(with: responseBody) as? [String: Any] {
                XCTAssertEqual(json["status"] as? Int, 401)
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func testAPIClientStatusMapping200() throws {
        let data = Data()
        
        do {
            try APIClient.mapStatus(statusCode: 200, data: data)
            // Expected - should not throw
        } catch {
            XCTFail("Unexpected error for 200 status: \(error)")
        }
    }
    
    func testAPIClientIntegrationWith402() async throws {
        let transport: APIClient.Transport = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 402,
                httpVersion: "HTTP/1.1",
                headerFields: nil
            )!
            return (Data(), response)
        }
        
        let client = APIClient(transport: transport)
        
        do {
            let _: ReverseGeocodeResponse = try await client.reverseGeocode(
                latitude: -34.9285,
                longitude: 138.6007,
                localityLanguage: "en"
            )
            XCTFail("Expected fairUseViolation error")
        } catch BigDataCloudError.fairUseViolation {
            // Expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func testAPIClientIntegrationWith400() async throws {
        let body = """
        {"status":401,"description":"invalid coordinates..."}
        """.data(using: .utf8)!
        
        let transport: APIClient.Transport = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 400,
                httpVersion: "HTTP/1.1",
                headerFields: nil
            )!
            return (body, response)
        }
        
        let client = APIClient(transport: transport)
        
        do {
            let _: ReverseGeocodeResponse = try await client.reverseGeocode(
                latitude: 999.0,
                longitude: 999.0,
                localityLanguage: "en"
            )
            XCTFail("Expected httpError")
        } catch BigDataCloudError.httpError(let statusCode, let responseBody) {
            XCTAssertEqual(statusCode, 400)
            XCTAssertNotNil(responseBody)
            if let json = try? JSONSerialization.jsonObject(with: responseBody) as? [String: Any] {
                XCTAssertEqual(json["status"] as? Int, 401)
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    // MARK: - Integration Tests (Mock)
    
    func testGeocodeResultWrapping() {
        let response = ReverseGeocodeResponse(
            latitude: -34.9285,
            longitude: 138.6007,
            lookupSource: .coordinates,
            localityLanguageRequested: "en",
            continent: "Oceania",
            continentCode: "OC",
            countryName: "Australia",
            countryCode: "AU",
            principalSubdivision: "South Australia",
            principalSubdivisionCode: "AU-SA",
            city: "Adelaide",
            locality: "Adelaide city centre",
            postcode: "5000",
            plusCode: "4QQW3JC2+J7",
            localityInfo: LocalityInfo(administrative: [], informative: []),
            fips: nil,
            csdCode: nil
        )
        
        let result = GeocodeResult(response: response)
        XCTAssertEqual(result.response.city, "Adelaide")
        XCTAssertEqual(result.response.lookupSource, .coordinates)
    }
}
