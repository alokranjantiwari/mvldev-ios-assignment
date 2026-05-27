import Foundation
import CoreLocation

struct Coordinate: Equatable, Sendable, Hashable {
    let latitude: Double
    let longitude: Double

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension CLLocationCoordinate2D {
    var domain: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }
}
