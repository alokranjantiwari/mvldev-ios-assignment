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
                let store = container.value.makeLocationDetailStore(pin: pin, slot: slot)
                LocationDetailView(store: store)
            }

        case .bookingConfirm:
            if let pinA = coordinator.mapStore.state.locationA,
               let pinB = coordinator.mapStore.state.locationB {
                let store = container.value.makeBookingConfirmStore(pinA: pinA, pinB: pinB)
                BookingConfirmView(store: store)
            }

        case .bookingHistory:
            BookingHistoryView(store: coordinator.bookingHistoryStore)

        case .cachedLocations(let slot):
            let store = container.value.makeCachedLocationsStore(slot: slot)
            CachedLocationsView(store: store)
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
