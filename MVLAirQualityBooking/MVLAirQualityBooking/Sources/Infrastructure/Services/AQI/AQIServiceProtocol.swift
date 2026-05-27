import Foundation

/// Infrastructure-layer protocol for raw AQI API calls.
/// Operates on DTOs — mapping to domain entities happens in the repository.
protocol AQIServiceProtocol: Sendable {
    /// Fetch AQI for the nearest station to the given coordinates.
    /// WAQI endpoint: /feed/geo:{lat};{lng}/?token={TOKEN}
    func fetchAQI(lat: Double, lng: Double) async throws -> WAQIGeoFeedResponse
}
