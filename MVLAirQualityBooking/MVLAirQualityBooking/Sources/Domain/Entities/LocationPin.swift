import Foundation

struct LocationPin: Identifiable, Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
    let aqi: Int
    let address: String
    var nickname: String?

    var displayName: String {
        if let nickname, !nickname.isEmpty { return nickname }
        return address
    }
}

enum LocationSlot: String, Sendable {
    case a = "A"
    case b = "B"
}
