import Foundation

/// Domain entity for a completed booking (from POST /books response or GET /books history).
struct BookingRecord: Identifiable, Equatable, Sendable {
    let id: UUID
    let locationA: BookingLocation
    let locationB: BookingLocation
    let price: Double
}

struct BookingLocation: Equatable, Sendable {
    let coordinate: Coordinate
    let aqi: Int
    let name: String
}
