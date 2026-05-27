import Foundation

/// Domain-layer contract for geocoding operations.
protocol GeocodingRepositoryProtocol: Sendable {
    /// Reverse geocode a coordinate into a structured address.
    func reverseGeocode(coordinate: Coordinate) async throws -> GeocodedAddress
}
