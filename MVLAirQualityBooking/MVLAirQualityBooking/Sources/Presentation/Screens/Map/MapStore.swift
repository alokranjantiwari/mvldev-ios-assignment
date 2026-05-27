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
    var hasCachedLocations: Bool = false   // used to enable/disable empty label tap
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
    case labelTapped(LocationSlot)
    case bookTapped
    /// Returned from Screen 2 with updated pin (nickname)
    case locationUpdated(LocationPin, LocationSlot)
    /// Row tapped on Screen 4 — prefill both slots
    case prefillFromHistory(BookingRecord)
    /// Cache state refreshed
    case cachedLocationsUpdated(Bool)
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

        case .labelTapped, .bookTapped:
            break // Navigation handled in MapView

        case .locationUpdated(let pin, let slot):
            if slot == .a { state.locationA = pin } else { state.locationB = pin }

        case .prefillFromHistory(let record):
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
            // Re-fetch live AQI — may have changed since history was recorded
            scheduleAQIFetch(for: record.locationA.coordinate)

        case .cachedLocationsUpdated(let hasAny):
            state.hasCachedLocations = hasAny

        case .reset:
            debounceTask?.cancel()
            setLocationTask?.cancel()
            state = MapState()

        case .clearError:
            state.error = nil
        }
    }

    // MARK: - Private

    /// Debounce AQI fetch: cancels previous task, waits 500ms, then fires.
    private func scheduleAQIFetch(for coordinate: Coordinate) {
        debounceTask?.cancel()
        state.isLoadingAQI = false
        debounceTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms debounce
            guard !Task.isCancelled else { return }
            await self.fetchAQI(for: coordinate)
        }
    }

    private func fetchAQI(for coordinate: Coordinate) async {
        guard !Task.isCancelled else { return }
        state.isLoadingAQI = true
        do {
            let aqi = try await aqiRepository.fetchAQI(coordinate: coordinate)
            guard !Task.isCancelled else { return }
            dispatch(.aqiFetched(aqi))
        } catch {
            guard !Task.isCancelled else { return }
            // Silent fail — AQI badge shows "--", no error alert
            dispatch(.aqiFetched(nil))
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
            let pin = LocationPin(
                id: UUID(),
                coordinate: coordinate,
                aqi: aqi ?? 0,
                address: address.administrativeName
            )
            dispatch(.locationFetched(pin, slot))
        } catch {
            guard !Task.isCancelled else { return }
            dispatch(.locationFetchFailed(error.localizedDescription))
        }
    }
}
