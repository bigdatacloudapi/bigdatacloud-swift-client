# BigDataCloud Swift Client

[![Swift](https://img.shields.io/badge/Swift-5.9+-orange)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-iOS%2015%20%7C%20macOS%2012%20%7C%20tvOS%2015%20%7C%20watchOS%208-blue)](Package.swift)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Official Swift client library for BigDataCloud's free reverse geocoding API — resolve the current device's GPS location to a readable place name.

**No API key required.** Uses `api.bigdatacloud.net`.

> **For server-side use:** This library is for **client-side use only**. They resolve the current device's real-time GPS location only. For server-side applications, cached/stored coordinates, or batch geocoding, use the [BigDataCloud server SDKs](https://www.bigdatacloud.com/docs/sdks) with an API key (50,000 free queries/month).

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies** and enter:
```
https://github.com/bigdatacloudapi/bigdatacloud-swift-client
```

Or add to your `Package.swift`:
```swift
dependencies: [
    .package(url: "https://github.com/bigdatacloudapi/bigdatacloud-swift-client", from: "1.0.1"),
],
targets: [
    .target(name: "YourTarget", dependencies: ["BigDataCloudClient"]),
]
```

## Quick Start

```swift
import BigDataCloudClient

let client = BigDataCloudClient()

// Resolves the user's location — GPS preferred, IP fallback if denied
let result = try await client.reverseGeocode()
print("\(result.response.city), \(result.response.countryName)")
print("Lookup source: \(result.response.lookupSource)") // .coordinates or .ipGeolocation
```

## Response Fields

The `ReverseGeocodeResponse` includes:

- `latitude`, `longitude` — coordinates used (may be nil)
- `lookupSource` — `.coordinates` (GPS) or `.ipGeolocation` (fallback)
- `city`, `locality` — city and district/suburb
- `postcode` — postal code (optional)
- `principalSubdivision`, `principalSubdivisionCode` — state/province
- `countryName`, `countryCode` — ISO 3166-1 alpha-2 country code
- `continent`, `continentCode`
- `plusCode` — Plus Code
- `localityInfo` — administrative and informative areas with names, ISO codes, and levels
- `fips` (US), `csdCode` (Canada) — optional region codes

## Location Strategy

The library follows a two-tier location priority:

1. **GPS location** — always requested first. Requests a fresh fix and rejects any fix older than 10 seconds. Best accuracy.
2. **IP-based** — only when the user denies location access. Always clearly indicated via `lookupSource: .ipGeolocation`.

Always show the user what lookup source is in use — never silently present IP-based results as GPS-based.

```swift
let result = try await client.reverseGeocode()

switch result.response.lookupSource {
case .coordinates:
    print("GPS location: \(result.response.city)")
case .ipGeolocation:
    // Inform the user — this is a degraded fallback
    print("IP-based location: \(result.response.city) — enable location for better accuracy")
}
```

## Error Handling

```swift
do {
    let result = try await client.reverseGeocode()
    print(result.response.city)
} catch BigDataCloudError.fairUseViolation {
    // HTTP 402 — your IP may be temporarily banned
    print("Fair use violation. See https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api")
} catch BigDataCloudError.httpError(let statusCode, _) {
    print("API error: HTTP \(statusCode)")
} catch BigDataCloudError.networkError(let error) {
    print("Network error: \(error)")
} catch {
    print("Unexpected error: \(error)")
}
```

## Fair Use Policy

They resolve the current device's real-time GPS location only. See the [Fair Use Policy](https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api).

This library uses `api.bigdatacloud.net`, governed by BigDataCloud's Free Client-Side API Fair Use Policy.

**Key rules:**

- **Client-side only.** Requests must originate from the device whose location is being resolved.
- **Real-time coordinates only.** Only the current, live location of the calling device is permitted. Pre-stored, cached, or externally-sourced coordinates are **not allowed**.
- **Fresh fix required.** The library requests a fresh fix and rejects any fix older than 10 seconds.
- **User consent required.** Coordinates must be obtained via platform geolocation APIs (GPS/WiFi) with the user's permission.

Violations may result in a **temporary IP-level ban** (HTTP 402, mapped to `BigDataCloudError.fairUseViolation`). You can request a review via the contact page.

If your use case doesn't fit — for example server-side use, batch geocoding, or you already have coordinates from another source — use the [server-side reverse geocoding API](https://www.bigdatacloud.com/docs/sdks) instead. It includes 50,000 free queries per month with an API key.

## Privacy

Requests to this free endpoint carry no API key, so BigDataCloud cannot link them to any app, website or person. BigDataCloud does not log requests in full; it keeps only limited samples of request data for service monitoring and abuse prevention. See the [BigDataCloud Privacy and Cookie Policy](https://www.bigdatacloud.com/privacy-and-cookie-policy).

The library itself does not store or log coordinates on the device.

## Example: SwiftUI Integration

```swift
import SwiftUI
import BigDataCloudClient

struct ContentView: View {
    @State private var location: String = "Loading..."
    @State private var lookupSource: LookupSource?
    
    let client = BigDataCloudClient()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Your Location")
                .font(.headline)
            
            Text(location)
                .font(.title2)
            
            if let source = lookupSource {
                Badge(source: source)
            }
            
            Button("Refresh") {
                Task { await loadLocation() }
            }
        }
        .padding()
        .task { await loadLocation() }
    }
    
    func loadLocation() async {
        do {
            let result = try await client.reverseGeocode()
            location = "\(result.response.city), \(result.response.countryName)"
            lookupSource = result.response.lookupSource
        } catch BigDataCloudError.fairUseViolation {
            location = "Fair use violation — IP may be banned"
        } catch {
            location = "Error: \(error.localizedDescription)"
        }
    }
}

struct Badge: View {
    let source: LookupSource
    
    var body: some View {
        HStack {
            Image(systemName: source == .coordinates ? "location.fill" : "wifi")
            Text(source == .coordinates ? "GPS" : "IP-based")
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(source == .coordinates ? Color.green : Color.orange)
        .foregroundColor(.white)
        .cornerRadius(8)
    }
}
```

## Info.plist

Add the appropriate location usage description to your `Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Used to show your current city and country.</string>
```

## API Documentation

See the [Free Reverse Geocode to City API](https://www.bigdatacloud.com/docs/api/free-reverse-geocode-to-city-api) documentation for full details.

## Requirements

- iOS 15+ / macOS 12+ / tvOS 15+ / watchOS 8+
- Swift 5.9+
- No external dependencies — Foundation + CoreLocation only (CoreLocation on platforms that support it)

## License

MIT — see [LICENSE](LICENSE).
