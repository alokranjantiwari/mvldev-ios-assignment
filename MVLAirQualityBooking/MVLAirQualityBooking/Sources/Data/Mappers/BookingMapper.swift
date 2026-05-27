import Foundation

/// Maps Booking DTOs → Domain entities.
enum BookingMapper {

    /// Maps POST /books response → BookingRecord
    static func toDomain(_ dto: PostBooksResponse) -> BookingRecord {
        BookingRecord(
            id: UUID(),
            bookingId: dto.id,          // server-assigned ID (optional per spec)
            locationA: toLocation(dto.a),
            locationB: toLocation(dto.b),
            price: dto.price
        )
    }

    /// Maps GET /books list item → BookingRecord
    static func toDomain(_ dto: BookRecordDTO) -> BookingRecord {
        BookingRecord(
            id: UUID(),
            bookingId: nil,             // history items don't carry booking ID in spec
            locationA: toLocation(dto.a),
            locationB: toLocation(dto.b),
            price: dto.price
        )
    }

    private static func toLocation(_ dto: BookLocationDTO) -> BookingLocation {
        BookingLocation(
            coordinate: Coordinate(latitude: dto.latitude, longitude: dto.longitude),
            aqi: dto.aqi,
            name: dto.name
        )
    }
}
