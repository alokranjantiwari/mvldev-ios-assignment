import SwiftUI

// MARK: - Stable route hosts (@StateObject survives parent map updates)

struct LocationDetailRouteView: View {
    @StateObject private var store: LocationDetailStore

    init(pin: LocationPin, slot: LocationSlot, container: AppContainer) {
        _store = StateObject(
            wrappedValue: container.makeLocationDetailStore(pin: pin, slot: slot)
        )
    }

    var body: some View {
        LocationDetailView(store: store)
    }
}

struct BookingConfirmRouteView: View {
    @StateObject private var store: BookingConfirmStore

    init(pinA: LocationPin, pinB: LocationPin, container: AppContainer) {
        _store = StateObject(
            wrappedValue: container.makeBookingConfirmStore(pinA: pinA, pinB: pinB)
        )
    }

    var body: some View {
        BookingConfirmView(store: store)
    }
}

struct CachedLocationsRouteView: View {
    @StateObject private var store: CachedLocationsStore

    init(slot: LocationSlot, container: AppContainer) {
        _store = StateObject(
            wrappedValue: container.makeCachedLocationsStore(slot: slot)
        )
    }

    var body: some View {
        CachedLocationsView(store: store)
    }
}

// MARK: - Missing route fallback

struct NavigationFallbackView: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        ContentUnavailableView(
            "Unavailable",
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
        .onAppear(perform: onDismiss)
    }
}
