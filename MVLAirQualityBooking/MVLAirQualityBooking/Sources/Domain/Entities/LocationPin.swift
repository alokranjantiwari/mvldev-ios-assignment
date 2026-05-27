import Foundation

/// Domain entity representing a user-selected map location.
/// Holds both AQI and address — the core unit of the app's business logic.
/// UUID is the stable identity — never use coordinates alone.
struct LocationPin: Identifiable, Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
    let aqi: Int
    let address: String         // top-2 administrative names joined by ", "
    var nickname: String?       // user-assigned, max 20 chars, optional

    /// Display label: nickname if set, otherwise address
    var displayName: String {
        if let nickname, !nickname.isEmpty { return nickname }
        return address
    }
}

/// Which slot (A or B) a location is assigned to
enum LocationSlot: String, Sendable {
    case a = "A"
    case b = "B"
}
