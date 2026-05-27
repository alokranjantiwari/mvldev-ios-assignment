import Foundation

/// Domain entity for a reverse-geocoded address.
/// Address is derived from BigDataCloud localityInfo.administrative —
/// top 2 entries sorted by `order` ascending, names joined with ", ".
struct GeocodedAddress: Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
    /// The formatted address: top-2 administrative names by order, e.g. "Seoul, Seocho District"
    let administrativeName: String
}
