import Foundation

/// Domain entity for a completed booking.
/// `id` is the local UUID for list identity.
/// `bookingId` is the server-assigned ID from the POST /books response (optional per spec).
struct BookingRecord: Identifiable, Equatable, Sendable {
    let id: UUID            // local identity for SwiftUI List
    let bookingId: String?  // server-assigned, e.g. "BK-A1B2C3D4"
    let locationA: BookingLocation
    let locationB: BookingLocation
    let price: Double
}

struct BookingLocation: Equatable, Sendable {
    let coordinate: Coordinate
    let aqi: Int
    let name: String
}
