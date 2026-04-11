import BigDataCloudClient
import SwiftUI

// MARK: - Example 1: Simple SwiftUI view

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

                    // Always show accuracy level — never silently use IP-based
                    accuracyBadge(for: result.accuracy)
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
    private func accuracyBadge(for accuracy: AccuracyLevel) -> some View {
        switch accuracy {
        case .fine:
            Label("GPS location", systemImage: "location.fill")
                .font(.caption)
                .foregroundStyle(.green)
        case .coarse:
            Label("Approximate location", systemImage: "location")
                .font(.caption)
                .foregroundStyle(.orange)
        case .ipBased:
            // Always inform the user when falling back to IP
            Label("IP-based location — enable location for better accuracy", systemImage: "location.slash")
                .font(.caption)
                .foregroundStyle(.red)
        }
    }

    @MainActor
    private func locate() async {
        loading = true
        error = nil
        do {
            result = try await client.reverseGeocode()
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - Example 2: Roaming detection

struct RoamingView: View {
    @State private var roaming: RoamingResponse?
    private let client = BigDataCloudClient()

    var body: some View {
        VStack {
            if let roaming {
                if roaming.isRoaming == true {
                    Text("You are roaming in \(roaming.roamingCountryName ?? "unknown")")
                } else {
                    Text("Not roaming — home network detected")
                }
            }
            Button("Check Roaming") {
                Task {
                    roaming = try? await client.amIRoaming()
                }
            }
        }
    }
}

// MARK: - Example 3: Using existing coordinates

func geocodeKnownLocation() async throws {
    let client = BigDataCloudClient(localityLanguage: "en")
    // Pass the accuracy that reflects how you obtained the coordinates
    let result = try await client.reverseGeocode(
        latitude: -33.8688,
        longitude: 151.2093,
        accuracy: .fine  // set to .coarse if from network/cell, not GPS
    )
    print("\(result.response.city), \(result.response.countryName) (\(result.accuracy))")
}
