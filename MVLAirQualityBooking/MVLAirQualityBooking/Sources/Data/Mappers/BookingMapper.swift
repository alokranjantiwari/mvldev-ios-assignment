import Foundation

/// Maps Booking DTOs → Domain entities.
/// Coordinate is defined in Domain/Entities/Coordinate.swift — not here.
enum BookingMapper {
    static func toDomain(_ dto: PostBooksResponse) -> BookingRecord {
        BookingRecord(
            id: UUID(),
            locationA: toLocation(dto.a),
            locationB: toLocation(dto.b),
            price: dto.price
        )
    }

    static func toDomain(_ dto: BookRecordDTO) -> BookingRecord {
        BookingRecord(
            id: UUID(),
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
