import SwiftUI

/// Root navigation container. Coordinator owns the NavigationPath.
/// Views are built here based on AppRoute — never inside individual views.
struct RootView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var container: AppContainerBox

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            MapView(store: coordinator.mapStore)
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {

        case .locationDetail(let pinID, let slot):
            if let pin = pin(for: pinID, slot: slot) {
                LocationDetailRouteView(
                    pin: pin,
                    slot: slot,
                    container: container.value
                )
            } else {
                NavigationFallbackView(message: "This location is no longer on the map.") {
                    coordinator.pop()
                }
            }

        case .bookingConfirm:
            if let pinA = coordinator.mapStore.state.locationA,
               let pinB = coordinator.mapStore.state.locationB {
                BookingConfirmRouteView(
                    pinA: pinA,
                    pinB: pinB,
                    container: container.value
                )
            } else {
                NavigationFallbackView(message: "Set locations A and B before booking.") {
                    coordinator.pop()
                }
            }

        case .bookingHistory:
            BookingHistoryView(store: coordinator.bookingHistoryStore)

        case .cachedLocations(let slot):
            CachedLocationsRouteView(
                slot: slot,
                container: container.value
            )
        }
    }

    private func pin(for id: UUID, slot: LocationSlot) -> LocationPin? {
        switch slot {
        case .a: return coordinator.mapStore.state.locationA
        case .b: return coordinator.mapStore.state.locationB
        }
    }
}

/// Box wrapper so AppContainer (non-ObservableObject) can be passed as EnvironmentObject
final class AppContainerBox: ObservableObject {
    let value: AppContainer
    init(_ container: AppContainer) { self.value = container }
}
