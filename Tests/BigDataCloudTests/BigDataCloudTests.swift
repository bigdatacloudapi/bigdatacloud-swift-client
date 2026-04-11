// Tests are designed to run via Xcode's test runner (cmd+U).
// Swift Package Manager on command line requires full Xcode SDK for XCTest/Testing.
//
// To run: open Package.swift in Xcode → Product → Test (⌘U)

import Foundation
@testable import BigDataCloudClient

// Model decoding smoke tests — callable from Xcode tests or a main executable
func runTests() throws {
    // Test 1: ReverseGeocodeResponse decoding + localityName → locality mapping
    let geoJSON = """
    {
        "city": "Sydney", "localityName": "Sydney", "postcode": "2000",
        "plusCode": "4RRH46J5+FP", "principalSubdivision": "New South Wales",
        "principalSubdivisionCode": "AU-NSW", "countryName": "Australia",
        "countryCode": "AU", "continent": "Oceania", "continentCode": "OC",
        "isEuropeanUnion": false,
        "localityInfo": {
            "administrative": [
                {"name":"Australia","description":"country","isoName":"Australia","isoCode":"AU","adminLevel":2,"order":1}
            ],
            "informative": []
        }
    }
    """.data(using: .utf8)!

    let geo = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: geoJSON)
    assert(geo.city == "Sydney", "city")
    assert(geo.locality == "Sydney", "locality (mapped from localityName)")
    assert(geo.countryCode == "AU", "countryCode")
    assert(geo.isEuropeanUnion == false, "isEuropeanUnion")
    assert(geo.localityInfo.administrative.count == 1, "admin areas")
    assert(geo.localityInfo.administrative[0].isoCode == "AU", "isoCode")
    print("✓ ReverseGeocodeResponse decoding")

    // Test 2: RoamingResponse — roaming
    let roamingJSON = """
    {"isRoaming":true,"roamingCountryCode":"JP","roamingCountryName":"Japan",
     "simRegisteredCountryCode":"AU","simRegisteredCountryName":"Australia"}
    """.data(using: .utf8)!

    let roaming = try JSONDecoder().decode(RoamingResponse.self, from: roamingJSON)
    assert(roaming.isRoaming == true, "isRoaming")
    assert(roaming.roamingCountryCode == "JP", "roamingCountryCode")
    assert(roaming.simRegisteredCountryCode == "AU", "simRegisteredCountryCode")
    print("✓ RoamingResponse decoding (roaming)")

    // Test 3: RoamingResponse — not roaming
    let notRoamingJSON = """{"isRoaming":false}""".data(using: .utf8)!
    let notRoaming = try JSONDecoder().decode(RoamingResponse.self, from: notRoamingJSON)
    assert(notRoaming.isRoaming == false, "not roaming")
    assert(notRoaming.roamingCountryCode == nil, "no roaming country")
    print("✓ RoamingResponse decoding (not roaming)")

    // Test 4: AccuracyLevel raw values
    assert(AccuracyLevel.fine.rawValue == "FINE", "fine")
    assert(AccuracyLevel.coarse.rawValue == "COARSE", "coarse")
    assert(AccuracyLevel.ipBased.rawValue == "IP_BASED", "ipBased")
    print("✓ AccuracyLevel raw values")

    print("\nAll tests passed ✓")
}
