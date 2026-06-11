import Foundation

/// Mock geocoding service — loads response from MockGeocodingResponse.json.
/// Mirrors the exact real response structure so business logic is identical in both modes.
final class MockGeocodingService: GeocodingServiceProtocol, Sendable {
    nonisolated(unsafe) var shouldFail: Bool = false

    private static let cachedResponse: BigDataCloudResponse? = {
        guard let url = Bundle.main.url(forResource: "MockGeocodingResponse", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(BigDataCloudResponse.self, from: data)
        else { return nil }
        return decoded
    }()

    func reverseGeocode(lat: Double, lng: Double) async throws -> BigDataCloudResponse {
        try await Task.sleep(nanoseconds: 200_000_000) // 0.2s simulated latency
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        guard let response = Self.cachedResponse else {
            throw HTTPClientError.networkError(underlying: URLError(.fileDoesNotExist))
        }
        // lat/lng from DTO are unused — GeocodingMapper receives the real coordinate separately
        return response
    }
}
