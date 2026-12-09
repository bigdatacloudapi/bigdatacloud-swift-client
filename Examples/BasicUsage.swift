import BigDataCloudClient
import SwiftUI

// MARK: - Example: SwiftUI Integration with Lookup Source Badge

struct LocationView: View {
    @State private var result: GeocodeResult?
    @State private var error: String?
    @State private var loading = false

    private let client = BigDataCloudClient()

    var body: some View {
        VStack(spacing: 16) {
            if loading {
                ProgressView("Locating…")
            } else if let result {
                VStack(alignment: .leading, spacing: 8) {
                    Text(result.response.city)
                        .font(.title2.bold())
                    Text(result.response.countryName)
                        .foregroundStyle(.secondary)

                    if let locality = result.response.locality, !locality.isEmpty {
                        Text(locality)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    if let postcode = result.response.postcode {
                        Text("Postcode: \(postcode)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    // Always show lookup source — never silently use IP-based
                    lookupSourceBadge(for: result.response.lookupSource)
                }
            } else if let error {
                Text(error).foregroundStyle(.red)
            }

            Button("Get My Location") {
                Task { await locate() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    @ViewBuilder
    private func lookupSourceBadge(for source: LookupSource) -> some View {
        switch source {
        case .coordinates:
            Label("GPS location", systemImage: "location.fill")
                .font(.caption)
                .foregroundStyle(.green)
        case .ipGeolocation:
            // Always inform the user when falling back to IP
            Label("IP-based location — enable location for better accuracy", systemImage: "location.slash")
                .font(.caption)
                .foregroundStyle(.orange)
        }
    }

    @MainActor
    private func locate() async {
        loading = true
        error = nil
        do {
            result = try await client.reverseGeocode()
        } catch BigDataCloudError.fairUseViolation {
            self.error = "Fair use violation (HTTP 402). Your IP may be temporarily banned."
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - Fair use policy
//
// This API is governed by BigDataCloud's Fair Use Policy:
// https://www.bigdatacloud.com/docs/article/fair-use-policy-for-free-client-side-reverse-geocoding-api
//
// They resolve the current device's real-time GPS location only.
// Pre-stored, cached or externally-sourced coordinates are NOT allowed and
// may result in a temporary IP-level ban (HTTP 402). You can request a review.
//
// For server-side use, batch geocoding, or coordinates you already have,
// use the server-side API — it includes 50,000 free queries/month with an API key:
// https://www.bigdatacloud.com/docs/sdks
