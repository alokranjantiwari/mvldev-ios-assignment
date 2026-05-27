import Foundation

/// Domain-layer contract for fetching AQI data.
protocol AQIRepositoryProtocol: Sendable {
    /// Fetch AQI value for the nearest station to the given coordinate.
    /// Returns nil if the station reports unavailable data.
    func fetchAQI(coordinate: Coordinate) async throws -> Int?
}
