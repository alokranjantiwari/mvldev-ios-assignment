import Foundation

/// Data-layer implementation of BookingRepositoryProtocol.
final class BookingRepository: BookingRepositoryProtocol, Sendable {
    private let service: BookingServiceProtocol

    init(service: BookingServiceProtocol) {
        self.service = service
    }

    func createBooking(pinA: LocationPin, pinB: LocationPin) async throws -> BookingRecord {
        let request = PostBooksRequest(
            a: BookLocationDTO(
                latitude: pinA.coordinate.latitude,
                longitude: pinA.coordinate.longitude,
                aqi: pinA.aqi,
                name: pinA.displayName
            ),
            b: BookLocationDTO(
                latitude: pinB.coordinate.latitude,
                longitude: pinB.coordinate.longitude,
                aqi: pinB.aqi,
                name: pinB.displayName
            )
        )
        let response = try await service.createBooking(request: request)
        return BookingMapper.toDomain(response)
    }

    func fetchBookings(year: Int, month: Int) async throws -> [BookingRecord] {
        let dtos = try await service.fetchBookings(year: year, month: month)
        return dtos.map { BookingMapper.toDomain($0) }
    }
}
