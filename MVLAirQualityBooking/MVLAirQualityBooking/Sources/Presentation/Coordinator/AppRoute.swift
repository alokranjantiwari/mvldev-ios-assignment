import Foundation

/// Type-safe navigation routes for the entire app.
/// Views never contain navigation logic — they dispatch to AppCoordinator.
enum AppRoute: Hashable {
    case locationDetail(pinID: UUID, slot: LocationSlot)
    case bookingConfirm
    case bookingHistory
    case cachedLocations(slot: LocationSlot)
}
