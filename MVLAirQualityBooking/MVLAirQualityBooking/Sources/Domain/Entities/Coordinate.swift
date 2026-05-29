import Foundation
import CoreLocation

struct Coordinate: Equatable, Sendable, Hashable {
    let latitude: Double
    let longitude: Double

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Rounded to 3 decimal places — matches cache key logic.
    func roundedToThreeDecimals() -> Coordinate {
        Coordinate(
            latitude: (latitude * 1000).rounded() / 1000,
            longitude: (longitude * 1000).rounded() / 1000
        )
    }

    /// True when two coordinates share the same 3dp cache key.
    func matchesCacheKey(_ other: Coordinate) -> Bool {
        roundedToThreeDecimals() == other.roundedToThreeDecimals()
    }
}

extension CLLocationCoordinate2D {
    var domain: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }
}
