import Foundation

struct GeocodedAddress: Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
    let administrativeName: String
}
