import Foundation

// MARK: - State

struct CachedLocationsState: Equatable {
    var locations: [LocationPin] = []
    var slot: LocationSlot
}

// MARK: - Action

enum CachedLocationsAction {
    case appeared
    case locationsLoaded([LocationPin])
    case locationSelected(LocationPin)
}

// MARK: - Store

@MainActor
final class CachedLocationsStore: ObservableObject {
    @Published private(set) var state: CachedLocationsState

    private let locationCache: LocationCache
    var onSelected: ((LocationPin, LocationSlot) -> Void)?

    init(slot: LocationSlot, locationCache: LocationCache) {
        self.state = CachedLocationsState(slot: slot)
        self.locationCache = locationCache
    }

    func dispatch(_ action: CachedLocationsAction) {
        switch action {

        case .appeared:
            Task { [weak self] in
                guard let self else { return }
                let pins = await self.locationCache.allPins()
                self.dispatch(.locationsLoaded(pins))
            }

        case .locationsLoaded(let pins):
            state.locations = pins

        case .locationSelected(let pin):
            onSelected?(pin, state.slot)
        }
    }
}
