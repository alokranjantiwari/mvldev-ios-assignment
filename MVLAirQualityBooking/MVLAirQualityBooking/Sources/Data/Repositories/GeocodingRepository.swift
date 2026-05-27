import Foundation

/// Data-layer implementation of GeocodingRepositoryProtocol.
final class GeocodingRepository: GeocodingRepositoryProtocol, Sendable {
    private let service: GeocodingServiceProtocol

    init(service: GeocodingServiceProtocol) {
        self.service = service
    }

    func reverseGeocode(coordinate: Coordinate) async throws -> GeocodedAddress {
        let dto = try await service.reverseGeocode(lat: coordinate.latitude, lng: coordinate.longitude)
        return GeocodingMapper.toDomain(dto, coordinate: coordinate)
    }
}
