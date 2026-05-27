import Foundation

protocol GeocodingRepositoryProtocol: Sendable {
    func reverseGeocode(coordinate: Coordinate) async throws -> GeocodedAddress
}
