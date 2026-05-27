import Foundation

protocol BookingRepositoryProtocol: Sendable {
    func createBooking(pinA: LocationPin, pinB: LocationPin) async throws -> BookingRecord

    func fetchBookings(year: Int, month: Int) async throws -> [BookingRecord]
}
