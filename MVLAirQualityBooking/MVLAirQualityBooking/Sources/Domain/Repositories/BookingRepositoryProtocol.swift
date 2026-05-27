import Foundation

/// Domain-layer contract for booking operations.
protocol BookingRepositoryProtocol: Sendable {
    /// POST /books — create a booking with A and B locations.
    func createBooking(pinA: LocationPin, pinB: LocationPin) async throws -> BookingRecord

    /// GET /books?year=X&month=Y — fetch booking history.
    func fetchBookings(year: Int, month: Int) async throws -> [BookingRecord]
}
