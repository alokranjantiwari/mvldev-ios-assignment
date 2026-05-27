import Foundation

/// Infrastructure-layer protocol for raw geocoding API calls.
/// BigDataCloud is reverse-geocode only — no forward search endpoint on free tier.
protocol GeocodingServiceProtocol: Sendable {
    func reverseGeocode(lat: Double, lng: Double) async throws -> BigDataCloudResponse
}
