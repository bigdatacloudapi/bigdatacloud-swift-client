# Changelog

All notable changes to the BigDataCloud Swift Client will be documented here.

This project follows [Semantic Versioning](https://semver.org/).

---

## [1.0.0] - 2026-04-11

### Initial Release
- `BigDataCloudClient` — async/await client for iOS 15+, macOS 12+, tvOS 15+, watchOS 8+
- `reverseGeocode()` — requests fine GPS first, coarse fallback, IP-based as last resort
- `reverseGeocode(latitude:longitude:)` — for when coordinates are already available
- `amIRoaming()` — detects roaming via IP vs SIM country comparison
- `AccuracyLevel` enum — `.fine`, `.coarse`, `.ipBased` — always exposed to caller
- `GeocodeResult` — response + accuracy level bundled together
- Typed models: `ReverseGeocodeResponse`, `RoamingResponse`, `LocalityInfo`, `AdministrativeArea`
- No API key required — uses `api.bigdatacloud.net` free endpoints
- Zero external dependencies — Foundation + CoreLocation only
- SwiftUI example included
