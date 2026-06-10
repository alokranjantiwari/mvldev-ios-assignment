import Foundation
import CoreLocation

// MARK: - State

struct MapState: Equatable {
    /// Default to Seoul — overridden immediately when user location arrives
    var centerCoordinate: Coordinate = Coordinate(latitude: 37.5665, longitude: 126.9780)
    var hasReceivedUserLocation: Bool = false
    var currentAQI: Int? = nil
    var isLoadingAQI: Bool = false
    var locationA: LocationPin? = nil
    var locationB: LocationPin? = nil
    var isSettingLocation: Bool = false
    var hasCachedLocations: Bool = false
    var error: String? = nil

    // MARK: Derived

    var buttonTitle: String {
        if locationA == nil { return "Set A" }
        if locationB == nil { return "Set B" }
        return "Book"
    }

    var buttonState: ButtonState {
        if locationA == nil { return .setA }
        if locationB == nil { return .setB }
        return .book
    }

    enum ButtonState: Equatable { case setA, setB, book }
}

// MARK: - Action

enum MapAction {
    /// User's device location received from CLLocationManager
    case userLocationReceived(Coordinate)
    /// Map region changed by user drag
    case mapMoved(Coordinate)
    case aqiFetched(Int?)
    case aqiFetchFailed(String)
    /// V button tapped (Set A / Set B)
    case setLocationTapped
    case locationFetched(LocationPin, LocationSlot)
    case locationFetchFailed(String)
    /// Set-location request abandoned (map moved before fetch completed).
    case setLocationDiscarded
    case labelTapped(LocationSlot)
    case bookTapped
    /// Returned from Screen 2 with updated pin (nickname)
    case locationUpdated(LocationPin, LocationSlot)
    /// Row tapped on Screen 4 — prefill both slots
    case prefillFromHistory(BookingRecord)
    /// Cache state refreshed
    case cachedLocationsUpdated(Bool)
    case refreshCacheState
    case reset
    case clearError
}

// MARK: - Store

@MainActor
final class MapStore: ObservableObject {
    @Published private(set) var state = MapState()

    private let aqiRepository: AQIRepositoryProtocol
    private let geocodingRepository: GeocodingRepositoryProtocol
    private let locationCache: LocationCache

    private var debounceTask: Task<Void, Never>?
    private var setLocationTask: Task<Void, Never>?
    /// Bumped on each debounced AQI request — stale responses are ignored.
    private var aqiFetchGeneration: UInt = 0

    init(
        aqiRepository: AQIRepositoryProtocol,
        geocodingRepository: GeocodingRepositoryProtocol,
        locationCache: LocationCache
    ) {
        self.aqiRepository = aqiRepository
        self.geocodingRepository = geocodingRepository
        self.locationCache = locationCache
    }

    // MARK: - Dispatch

    func dispatch(_ action: MapAction) {
        switch action {

        case .userLocationReceived(let coordinate):
            // Only move to user location once — on first fix
            guard !state.hasReceivedUserLocation else { return }
            state.hasReceivedUserLocation = true
            state.centerCoordinate = coordinate
            // Immediately fetch AQI for the user's actual location
            scheduleAQIFetch(for: coordinate)

        case .mapMoved(let coordinate):
            state.centerCoordinate = coordinate
            scheduleAQIFetch(for: coordinate)

        case .aqiFetched(let aqi):
            state.currentAQI = aqi
            state.isLoadingAQI = false

        case .aqiFetchFailed:
            // Silent fail for AQI badge — don't show error alert for background fetch
            state.isLoadingAQI = false

        case .setLocationTapped:
            guard !state.isSettingLocation else { return }
            let coordinate = state.centerCoordinate
            let slot: LocationSlot = state.locationA == nil ? .a : .b
            state.isSettingLocation = true
            setLocationTask?.cancel()
            setLocationTask = Task { [weak self] in
                guard let self else { return }
                await self.fetchAndSetLocation(coordinate: coordinate, slot: slot)
            }

        case .locationFetched(let pin, let slot):
            state.isSettingLocation = false
            if slot == .a { state.locationA = pin } else { state.locationB = pin }
            // Insert into cache and refresh hasCachedLocations flag
            Task { [weak self] in
                guard let self else { return }
                await self.locationCache.insert(pin)
                let count = await self.locationCache.allPins().count
                self.dispatch(.cachedLocationsUpdated(count > 0))
            }

        case .locationFetchFailed(let msg):
            state.isSettingLocation = false
            state.error = msg

        case .setLocationDiscarded:
            state.isSettingLocation = false

        case .labelTapped, .bookTapped:
            break // Navigation handled in MapView

        case .locationUpdated(let pin, let slot):
            if slot == .a { state.locationA = pin } else { state.locationB = pin }

        case .prefillFromHistory(let record):
            state.centerCoordinate = record.locationA.coordinate
            // Set both pins with the stored name as a placeholder address.
            // AQI will be re-fetched live below.
            state.locationA = LocationPin(
                id: UUID(),
                coordinate: record.locationA.coordinate,
                aqi: record.locationA.aqi,
                address: record.locationA.name
            )
            state.locationB = LocationPin(
                id: UUID(),
                coordinate: record.locationB.coordinate,
                aqi: record.locationB.aqi,
                address: record.locationB.name
            )
            // Re-fetch live AQI for the center badge (A's position)
            scheduleAQIFetch(for: record.locationA.coordinate)
            // Re-geocode both addresses and re-fetch both pin AQIs — spec requirement
            Task { [weak self] in
                guard let self else { return }
                await self.refetchAddresses(record: record)
                await self.refetchPinAQIs(record: record)
            }

        case .cachedLocationsUpdated(let hasAny):
            state.hasCachedLocations = hasAny

        case .refreshCacheState:
            Task { [weak self] in
                guard let self else { return }
                let count = await self.locationCache.allPins().count
                self.dispatch(.cachedLocationsUpdated(count > 0))
            }

        case .reset:
            debounceTask?.cancel()
            setLocationTask?.cancel()
            aqiFetchGeneration &+= 1
            state = MapState()
            dispatch(.refreshCacheState)

        case .clearError:
            state.error = nil
        }
    }

    // MARK: - Private

    /// Debounce AQI fetch: cancels previous task, waits 500ms, then fires.
    private func scheduleAQIFetch(for coordinate: Coordinate) {
        debounceTask?.cancel()
        aqiFetchGeneration &+= 1
        let generation = aqiFetchGeneration
        state.isLoadingAQI = true
        debounceTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms debounce
            guard !Task.isCancelled else { return }
            await self.fetchAQI(for: coordinate, generation: generation)
        }
    }

    private func fetchAQI(for coordinate: Coordinate, generation: UInt) async {
        guard !Task.isCancelled else { return }
        guard generation == aqiFetchGeneration else { return }
        guard state.centerCoordinate.matchesCacheKey(coordinate) else { return }

        state.isLoadingAQI = true
        do {
            let aqi = try await aqiRepository.fetchAQI(coordinate: coordinate)
            guard !Task.isCancelled else { return }
            guard generation == aqiFetchGeneration else { return }
            guard state.centerCoordinate.matchesCacheKey(coordinate) else { return }
            dispatch(.aqiFetched(aqi))
        } catch {
            guard !Task.isCancelled else { return }
            guard generation == aqiFetchGeneration else { return }
            guard state.centerCoordinate.matchesCacheKey(coordinate) else { return }
            dispatch(.aqiFetched(nil))
        }
    }

    /// Re-geocode both A and B coordinates from history to get fresh real addresses.
    /// This replaces the stored mock names with actual location names.
    private func refetchAddresses(record: BookingRecord) async {
        async let addrA = try? geocodingRepository.reverseGeocode(coordinate: record.locationA.coordinate)
        async let addrB = try? geocodingRepository.reverseGeocode(coordinate: record.locationB.coordinate)
        let (resolvedA, resolvedB) = await (addrA, addrB)

        if let addrA = resolvedA, var pinA = state.locationA {
            pinA = LocationPin(id: pinA.id, coordinate: pinA.coordinate,
                               aqi: pinA.aqi, address: addrA.administrativeName)
            dispatch(.locationUpdated(pinA, .a))
        }
        if let addrB = resolvedB, var pinB = state.locationB {
            pinB = LocationPin(id: pinB.id, coordinate: pinB.coordinate,
                               aqi: pinB.aqi, address: addrB.administrativeName)
            dispatch(.locationUpdated(pinB, .b))
        }
    }

    /// Re-fetches live AQI for both history pins and updates their stored values.
    private func refetchPinAQIs(record: BookingRecord) async {
        async let aqiA = try? aqiRepository.fetchAQI(coordinate: record.locationA.coordinate)
        async let aqiB = try? aqiRepository.fetchAQI(coordinate: record.locationB.coordinate)
        let (freshA, freshB) = await (aqiA, aqiB)

        if let freshAQI = freshA, let pinA = state.locationA {
            dispatch(.locationUpdated(
                LocationPin(id: pinA.id, coordinate: pinA.coordinate,
                            aqi: freshAQI, address: pinA.address, nickname: pinA.nickname),
                .a
            ))
        }
        if let freshAQI = freshB, let pinB = state.locationB {
            dispatch(.locationUpdated(
                LocationPin(id: pinB.id, coordinate: pinB.coordinate,
                            aqi: freshAQI, address: pinB.address, nickname: pinB.nickname),
                .b
            ))
        }
    }

    private func fetchAndSetLocation(coordinate: Coordinate, slot: LocationSlot) async {
        guard !Task.isCancelled else { return }
        do {
            // Fetch AQI and address concurrently
            async let aqiResult  = aqiRepository.fetchAQI(coordinate: coordinate)
            async let addrResult = geocodingRepository.reverseGeocode(coordinate: coordinate)
            let (aqi, address) = try await (aqiResult, addrResult)
            guard !Task.isCancelled else { return }
            guard state.centerCoordinate.matchesCacheKey(coordinate) else {
                dispatch(.setLocationDiscarded)
                return
            }
            guard let aqi else {
                dispatch(.locationFetchFailed("AQI unavailable for this location"))
                return
            }
            let pin = LocationPin(
                id: UUID(),
                coordinate: coordinate,
                aqi: aqi,
                address: address.administrativeName
            )
            dispatch(.locationFetched(pin, slot))
        } catch {
            guard !Task.isCancelled else { return }
            dispatch(.locationFetchFailed(error.localizedDescription))
        }
    }
}
