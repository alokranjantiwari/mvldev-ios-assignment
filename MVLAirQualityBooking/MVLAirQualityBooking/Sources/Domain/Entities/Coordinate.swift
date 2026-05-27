import Foundation
import CoreLocation

/// Domain entity for a geographic coordinate.
/// Defined here in the Domain layer — never in Data or Infrastructure.
struct Coordinate: Equatable, Sendable, Hashable {
    let latitude: Double
    let longitude: Double

    /// Convert to CoreLocation type for use in MapKit / CLLocationManager
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

// MARK: - CoreLocation → Domain

extension CLLocationCoordinate2D {
    var domain: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }
}
