import SwiftUI

/// Owns the navigation stack. Views dispatch actions here — never navigate themselves.
@MainActor
final class AppCoordinator: ObservableObject {
    @Published var path: NavigationPath = NavigationPath()

    // Shared stores — owned here, injected into views
    let mapStore: MapStore
    let bookingHistoryStore: BookingHistoryStore

    init(container: AppContainer) {
        self.mapStore = container.makeMapStore()
        self.bookingHistoryStore = container.makeBookingHistoryStore()
    }

    // MARK: - Navigation Actions

    func push(_ route: AppRoute) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path = NavigationPath()
    }

    /// Pops to map and clears map state (Screen 3 back per spec).
    func resetToMap() {
        mapStore.dispatch(.reset)
        popToRoot()
    }
}
