import SwiftUI

@main
struct MVLAirQualityBookingApp: App {
    // Single container instance — created once, shared everywhere
    @StateObject private var containerBox: AppContainerBox
    @StateObject private var coordinator: AppCoordinator

    init() {
        // AppContainer(mode: .real)  ← production
        // AppContainer(mode: .mock)  ← swap here for full mock mode
        let container = AppContainer(mode: .real)
        let box = AppContainerBox(container)
        let coord = AppCoordinator(container: container)
        _containerBox = StateObject(wrappedValue: box)
        _coordinator  = StateObject(wrappedValue: coord)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(coordinator)
                .environmentObject(containerBox)
        }
    }
}
