import Foundation

/// Single source of truth for all dependency injection.
/// Switch between mock and real with ONE line change.
///
///   AppContainer(mode: .real)  ← production
///   AppContainer(mode: .mock)  ← development / previews / tests
final class AppContainer {
    enum Mode { case real, mock }

    // MARK: - Shared Infrastructure (created once, shared across all stores)

    let locationCache = LocationCache()

    // MARK: - Repositories

    let aqiRepository: AQIRepositoryProtocol
    let geocodingRepository: GeocodingRepositoryProtocol
    let bookingRepository: BookingRepositoryProtocol

    // MARK: - Init

    init(mode: Mode = .real) {
        switch mode {
        case .real:
            // Swap MockBookingService → RealBookingService when backend is ready
            let httpClient = AlamofireHTTPClient()
            self.aqiRepository       = AQIRepository(service: RealAQIService(httpClient: httpClient))
            self.geocodingRepository = GeocodingRepository(service: RealGeocodingService(httpClient: httpClient))
            self.bookingRepository   = BookingRepository(service: MockBookingService())

        case .mock:
            self.aqiRepository       = AQIRepository(service: MockAQIService())
            self.geocodingRepository = GeocodingRepository(service: MockGeocodingService())
            self.bookingRepository   = BookingRepository(service: MockBookingService())
        }
    }

    // MARK: - Store Factories
    // Each factory creates a fresh store instance — stores are owned by the coordinator or view.

    @MainActor func makeMapStore() -> MapStore {
        MapStore(
            aqiRepository: aqiRepository,
            geocodingRepository: geocodingRepository,
            locationCache: locationCache
        )
    }

    @MainActor func makeBookingHistoryStore() -> BookingHistoryStore {
        BookingHistoryStore(bookingRepository: bookingRepository)
    }

    @MainActor func makeLocationDetailStore(pin: LocationPin, slot: LocationSlot) -> LocationDetailStore {
        LocationDetailStore(pin: pin, slot: slot, locationCache: locationCache)
    }

    @MainActor func makeBookingConfirmStore(pinA: LocationPin, pinB: LocationPin) -> BookingConfirmStore {
        BookingConfirmStore(pinA: pinA, pinB: pinB, bookingRepository: bookingRepository)
    }

    @MainActor func makeCachedLocationsStore(slot: LocationSlot) -> CachedLocationsStore {
        CachedLocationsStore(slot: slot, locationCache: locationCache)
    }
}

// MARK: - Preview Helper

extension AppContainer {
    static let preview = AppContainer(mode: .mock)
}
