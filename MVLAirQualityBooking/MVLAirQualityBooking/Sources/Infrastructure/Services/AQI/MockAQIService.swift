import Foundation

/// Mock AQI service for development, previews, and unit tests.
/// Returns deterministic values based on coordinates so different map positions
/// show visually different AQI during development.
final class MockAQIService: AQIServiceProtocol, Sendable {
    // nonisolated(unsafe) allows mutation from tests while satisfying Sendable in Swift 6
    nonisolated(unsafe) var shouldFail: Bool = false
    nonisolated(unsafe) var simulatedDelay: UInt64 = 300_000_000

    func fetchAQI(lat: Double, lng: Double) async throws -> WAQIGeoFeedResponse {
        try await Task.sleep(nanoseconds: simulatedDelay)
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        // Deterministic mock AQI: varies with position so map drag shows live-feeling updates
        let mockAQI = Int((abs(lat) * 10 + abs(lng)).truncatingRemainder(dividingBy: 200)) + 1
        return WAQIGeoFeedResponse(
            status: "ok",
            data: WAQIGeoFeedData(
                idx: 7397,
                aqi: mockAQI,
                time: WAQITimeDTO(v: 1481396400, s: "2025-05-27 12:00:00", tz: "+09:00"),
                city: WAQICityDTO(
                    name: "Mock Station",
                    url: nil,
                    geo: [lat, lng],
                    location: nil
                ),
                dominentpol: "pm25",
                iaqi: WAQIIaqiDTO(
                    pm25: WAQIPollutantDTO(v: Double(mockAQI)),
                    pm10: nil, no2: nil, o3: nil, co: nil, so2: nil
                )
            )
        )
    }
}
