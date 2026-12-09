# Changelog

All notable changes to the BigDataCloud Swift Client will be documented here.

This project follows [Semantic Versioning](https://semver.org/).

---

## [1.0.1] - 2026-12-09 (Unreleased)

### Breaking
- Removed `AccuracyLevel` enum — replaced with `LookupSource` from API
- Removed all roaming functionality (`amIRoaming()`, `RoamingResponse`)
- v1.0.0 models could not decode live responses; this release fixes the contract

### Fixed
- **API contract alignment**: Models now match the actual API response:
  - Use `locality` field (not `localityName`)
  - Remove `isEuropeanUnion` field (does not exist in API)
  - Make `postcode`, `isoName`, `isoCode`, `adminLevel` optional (can be missing or null)
  - Add `latitude`, `longitude`, `lookupSource`, `localityLanguageRequested` fields
  - Add optional `fips` (US) and `csdCode` (Canada) fields
  - Replace `AccuracyLevel` enum with `LookupSource` enum matching API values: "coordinates" and "ip geolocation"
- **Error handling**: 
  - HTTP 402 now maps to `BigDataCloudError.fairUseViolation` with clear message
  - Errors include response body for debugging
- **Location manager**: 
  - Serialise concurrent location requests (no overlapping CLLocationManager calls)
  - Request fresh fix with maximumAge 0 (platform equivalent)
- **Cross-platform**: 
  - CoreLocation code behind `#if canImport(CoreLocation)` for Linux compatibility
  - Import `FoundationNetworking` on Linux for URLSession support
  - Use callback-based URLSession API on Linux (async/await on Apple platforms)

### Removed
- Removed all roaming functionality (`amIRoaming()`, `RoamingResponse`) — not in scope for this library
- Removed public coordinate override method — violates fair use policy

### Added
- Comprehensive XCTest suite with fixtures for Adelaide, ocean points, IP geolocation, and error cases
- CI workflow (GitHub Actions) with Linux tests and macOS build/test
- Tag-triggered release workflow
- Swift Package Index configuration (`.spi.yml`)
- Example SwiftUI integration with lookup source badge
- **Privacy section** in README with approved wording about request logging and anonymity

### Changed
- Updated README with correct API fields, error handling including 402, fair use policy, and privacy section
- Updated install line to `from: "1.0.1"`
- Clarified fair use policy wording: client-side only, real-time coordinates only, fresh fix required

---

## [1.0.0] - 2026-04-11

### Initial Release
- `BigDataCloudClient` — async/await client for iOS 15+, macOS 12+, tvOS 15+, watchOS 8+
- `reverseGeocode()` — requests GPS first, IP-based fallback
- Typed models: `ReverseGeocodeResponse`, `LocalityInfo`, `AdministrativeArea`
- No API key required — uses `api.bigdatacloud.net` free endpoints
- Zero external dependencies — Foundation + CoreLocation only
