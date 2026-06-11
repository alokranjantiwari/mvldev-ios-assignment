# Architecture — MVL Air Quality Booking iOS App

---

## What Architecture Are We Using?

**MVVM + Coordinator + Repository + Network Layer + AppContainer DI**

| Component | Role |
|-----------|------|
| **MVVM** | View observes ViewModel (Store). ViewModel owns State. View never mutates data directly. |
| **Coordinator** | Owns the navigation stack. Views never push/pop screens themselves. |
| **Repository** | Abstracts data access behind a protocol. ViewModel never touches HTTP or cache directly. |
| **Network Layer** | Alamofire-backed HTTP client. Only layer that speaks to external APIs. |
| **AppContainer** | Single composition root. Creates and connects every object at startup. No DI library. |
| **Unidirectional flow** | View → Action → ViewModel → Repository → Network → State → View (one direction only). |

**What we deliberately did NOT use:**
- ❌ TCA (The Composable Architecture) — not needed, adds complexity
- ❌ UseCase / Interactor layer — would be over-engineering for this scope
- ❌ Swinject / Factory / any DI library — AppContainer does this with plain Swift
- ❌ Combine — async/await is cleaner and sufficient
- ❌ Storyboards / XIBs — all UI is SwiftUI code

---

## Layer Map

```
┌──────────────────────────────────────────────────────┐
│                   PRESENTATION                       │
│                                                      │
│   SwiftUI View  ◄──── @Published State               │
│        │                    ▲                        │
│        │ dispatch(Action)   │ mutates                │
│        ▼                    │                        │
│   ViewModel (Store)  ───────┘                        │
│        │                                             │
│        │ Coordinator.push / pop / reset              │
│        ▼                                             │
│   AppCoordinator  (NavigationPath)                   │
└────────────────────┬─────────────────────────────────┘
                     │ async/await calls Repository protocol
┌────────────────────▼─────────────────────────────────┐
│                  REPOSITORY LAYER                    │
│                                                      │
│   RepositoryProtocol  (interface used by ViewModel)  │
│        │                                             │
│   Repository Impl.  (checks cache, calls service)    │
│        │                                             │
│   Mapper  (DTO  ──►  Model)                          │
└────────────────────┬─────────────────────────────────┘
                     │ async/await calls Service protocol
┌────────────────────▼─────────────────────────────────┐
│            NETWORK / INFRASTRUCTURE LAYER            │
│                                                      │
│   ServiceProtocol  (interface used by Repository)    │
│        │                                             │
│   Real Service  ──►  HTTPClientProtocol              │
│                           │                          │
│                   AlamofireHTTPClient                │
│                           │                          │
│                    External API  🌐                  │
│                                                      │
│   Mock Service  ──►  JSON file in bundle             │
│                                                      │
│   Cache (actor)  ──  AQICache · LocationCache        │
└──────────────────────────────────────────────────────┘

Cross-cutting (used by all layers above):
┌──────────────────────────────────────────────────────┐
│                     MODELS                           │
│  Coordinate · LocationPin · GeocodedAddress          │
│  BookingRecord · BookingLocation                     │
│  (plain Swift structs, zero framework imports)       │
└──────────────────────────────────────────────────────┘

Startup wiring:
┌──────────────────────────────────────────────────────┐
│                  AppContainer (DI)                   │
│  Creates → Services → Repositories → ViewModels      │
│  One init(mode: .real / .mock) controls everything   │
└──────────────────────────────────────────────────────┘
```

---

## Communication Flow — Step by Step

### Rule
> Every arrow goes **downward** only.  
> View knows ViewModel. ViewModel knows Repository. Repository knows Service. Service knows HTTP.  
> Nothing in a lower layer knows about anything above it.

```
View
 │  dispatch(Action)
 ▼
ViewModel (Store)
 │  await repository.fetch(...)
 ▼
Repository
 │  cache hit?  ──yes──►  return cached Model
 │  cache miss
 │  await service.fetch(...)
 ▼
Service (Real or Mock)
 │  Real: await httpClient.get(url)
 │  Mock: load from JSON file
 ▼
AlamofireHTTPClient
 │  Alamofire.request → response → JSONDecoder → DTO
 ▼
External API  (WAQI / BigDataCloud)

──── response flows back up ────

AlamofireHTTPClient  returns  DTO
 ▼
Service  returns  DTO
 ▼
Repository  runs  Mapper(DTO)  →  Model
Repository  writes  cache
Repository  returns  Model
 ▼
ViewModel  updates  state.*  (@Published)
 ▼
View  re-renders  automatically  (SwiftUI binding)
```

---

## Each Layer — Responsibilities & Files

### 1. View (SwiftUI)
**What it does:** Renders UI from state. Sends user events to ViewModel.  
**What it does NOT do:** Never modifies data. Never calls APIs. Never navigates itself.

```
Screens/Map/MapView.swift
Screens/LocationDetail/LocationDetailView.swift
Screens/BookingConfirm/BookingConfirmView.swift
Screens/BookingHistory/BookingHistoryView.swift
Screens/CachedLocations/CachedLocationsView.swift
```

```swift
// View only dispatches — never mutates
Button("Set A") {
    store.dispatch(.setLocationTapped)
}
Text(store.state.currentAQI.map { "\($0)" } ?? "--")
```

---

### 2. ViewModel (Store)
**What it does:** Receives Actions. Runs async work. Updates State. Calls Repositories.  
**What it does NOT do:** No UIKit. No HTTP. No JSON. No navigation (delegates to Coordinator).

```
Screens/Map/MapStore.swift
Screens/LocationDetail/LocationDetailStore.swift
Screens/BookingConfirm/BookingConfirmStore.swift
Screens/BookingHistory/BookingHistoryStore.swift
Screens/CachedLocations/CachedLocationsStore.swift
```

```swift
@MainActor final class MapStore: ObservableObject {
    @Published private(set) var state = MapState()

    func dispatch(_ action: MapAction) {
        switch action {
        case .setLocationTapped:
            Task {
                let aqi  = try await aqiRepository.fetchAQI(coordinate: coord)
                let addr = try await geocodingRepository.reverseGeocode(coordinate: coord)
                dispatch(.locationFetched(pin, slot))
            }
        case .locationFetched(let pin, let slot):
            state.locationA = pin   // @Published → View re-renders
        }
    }
}
```

No UseCase sits between ViewModel and Repository.  
`ViewModel → Repository` is a direct async call.

---

### 3. Coordinator (Navigation)
**What it does:** Owns `NavigationPath`. Decides what screen to show. Holds long-lived ViewModels.  
**What it does NOT do:** No business logic. No data fetching.

```
Coordinator/AppCoordinator.swift
Coordinator/AppRoute.swift
Coordinator/RootView.swift
Coordinator/RouteDestinationViews.swift
```

```swift
@MainActor final class AppCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    let mapStore: MapStore           // long-lived — survives navigation

    func push(_ route: AppRoute)  { path.append(route) }
    func resetToMap()             { mapStore.dispatch(.reset); path = NavigationPath() }
}
```

Views call `coordinator.push(.bookingConfirm)` — never `NavigationLink` with direct view references.

---

### 4. Repository Layer
**What it does:** Protocol defines the contract. Implementation decides cache-first vs network. Runs Mapper on the raw DTO before returning a Model.  
**What it does NOT do:** No UI. No state. Never imported by a View directly.

```
Domain/Repositories/    ← protocols (interface only)
Data/Repositories/      ← implementations
Data/Mappers/           ← DTO → Model conversion
```

```swift
// Protocol — ViewModel depends on this, not the concrete class
protocol AQIRepositoryProtocol: Sendable {
    func fetchAQI(coordinate: Coordinate) async throws -> Int?
}

// Implementation — cache-first, then network
final class AQIRepository: AQIRepositoryProtocol {
    func fetchAQI(coordinate: Coordinate) async throws -> Int? {
        if let cached = await cache.lookup(coordinate) { return cached }
        let dto = try await service.fetchAQI(lat: lat, lng: lng)
        let aqi = AQIMapper.toAQIValue(dto)          // DTO → plain Int
        await cache.insert(aqi, for: coordinate)
        return aqi
    }
}
```

**Mappers** (same folder as repositories):
```
AQIMapper       WAQIGeoFeedResponse  →  Int?
GeocodingMapper BigDataCloudResponse →  GeocodedAddress
BookingMapper   PostBooksResponse    →  BookingRecord
```

---

### 5. Network / Infrastructure Layer
**What it does:** HTTP requests via Alamofire, JSON decoding into DTOs, caching.  
**What it does NOT do:** No business rules. No Model types. Speaks only DTOs.

#### Services (thin wrappers around HTTP)
```
Infrastructure/Services/AQI/RealAQIService.swift          → WAQI API
Infrastructure/Services/Geocoding/RealGeocodingService.swift  → BigDataCloud
Infrastructure/Services/Booking/MockBookingService.swift   → JSON bundle file
```

```swift
final class RealAQIService: AQIServiceProtocol {
    func fetchAQI(lat: Double, lng: Double) async throws -> WAQIGeoFeedResponse {
        let url = URL(string: "https://api.waqi.info/feed/geo:\(lat);\(lng)/?token=\(token)")!
        return try await httpClient.get(url: url, headers: [:])
        // httpClient decodes JSON → WAQIGeoFeedResponse (DTO)
    }
}
```

#### HTTP Client (Alamofire)
```
Infrastructure/Network/AlamofireHTTPClient.swift
Infrastructure/Network/HTTPClient.swift  (protocol)
```

```swift
protocol HTTPClientProtocol: Sendable {
    func get<T: Decodable & Sendable>(url: URL, headers: [String: String]) async throws -> T
}

final class AlamofireHTTPClient: HTTPClientProtocol {
    func get<T>(...) async throws -> T {
        // Alamofire.request → validate(200...299) → responseData → JSONDecoder → T
    }
}
```

#### Cache (Swift Actors)
```
Infrastructure/Cache/AQICache.swift       5-minute TTL · key = 3dp coordinate string
Infrastructure/Cache/LocationCache.swift  FIFO 50 · session-scoped · key = 3dp coordinate string
```

Both are `actor` types — safe to call from async contexts without locks.

#### DTOs (raw API shapes)
```
Infrastructure/Services/AQI/WAQIResponseDTO.swift
Infrastructure/Services/Geocoding/BigDataCloudResponseDTO.swift
Infrastructure/Services/Booking/BookingServiceProtocol.swift  (PostBooksRequest/Response, BookRecordDTO)
```

DTOs are `Decodable` structs that mirror the JSON exactly. They never leave the Infrastructure layer — Mappers convert them to Models before handing them to the Repository return value.

---

### 6. Models (Domain Entities)
**What they are:** Plain Swift structs. No framework imports. Used across all layers as the common language.

```
Domain/Entities/Coordinate.swift
Domain/Entities/LocationPin.swift
Domain/Entities/GeocodedAddress.swift
Domain/Entities/BookingRecord.swift
```

```swift
struct LocationPin: Equatable, Identifiable {
    let id: UUID
    let coordinate: Coordinate
    let aqi: Int
    let address: String
    let nickname: String?

    var displayName: String { nickname ?? address }   // ← used by every screen
}
```

---

### 7. AppContainer (DI Root)
**What it does:** Creates every concrete object. Injects them via constructors. One enum switch = mock or real.  
**What it does NOT do:** No business logic. Not a service locator.

```
DI/AppContainer.swift
```

```swift
final class AppContainer {
    enum Mode { case real, mock }

    let aqiRepository: AQIRepositoryProtocol
    let geocodingRepository: GeocodingRepositoryProtocol
    let bookingRepository: BookingRepositoryProtocol
    let locationCache: LocationCache

    init(mode: Mode = .real) {
        let http = AlamofireHTTPClient()
        locationCache = LocationCache()

        switch mode {
        case .real:
            aqiRepository       = AQIRepository(service: RealAQIService(httpClient: http))
            geocodingRepository = GeocodingRepository(service: RealGeocodingService(httpClient: http))
            bookingRepository   = BookingRepository(service: MockBookingService())   // no backend per spec
        case .mock:
            aqiRepository       = AQIRepository(service: MockAQIService())
            geocodingRepository = GeocodingRepository(service: MockGeocodingService())
            bookingRepository   = BookingRepository(service: MockBookingService())
        }
    }

    // Factory methods — create a new ViewModel per screen push
    @MainActor func makeMapStore() -> MapStore {
        MapStore(aqiRepository: aqiRepository,
                 geocodingRepository: geocodingRepository,
                 locationCache: locationCache)
    }
}
```

No Swinject, no Factory library, no property wrappers for DI. Just constructors.

---

## Full Data Flow Example — "User drags map, AQI updates"

```
1. User drags MKMapView
   │
   ▼
2. MKMapViewDelegate.regionDidChangeAnimated fires
   │  MapRepresentable.Coordinator.onRegionChanged(center)
   ▼
3. MapView receives callback
   │  store.dispatch(.mapMoved(coordinate))
   ▼
4. MapStore.dispatch(.mapMoved)
   │  state.centerCoordinate = coordinate
   │  scheduleAQIFetch(coordinate)          ← cancels previous Task, waits 500ms
   ▼
5. MapStore.fetchAQI(coordinate, generation)
   │  await aqiRepository.fetchAQI(coordinate)
   ▼
6. AQIRepository.fetchAQI
   │  await aqiCache.lookup(coordinate)     ← cache key = "37.566,126.978"
   │  → MISS
   │  await aqiService.fetchAQI(lat, lng)
   ▼
7. RealAQIService.fetchAQI
   │  url = "https://api.waqi.info/feed/geo:37.5665;126.9780/?token=…"
   │  await httpClient.get(url)
   ▼
8. AlamofireHTTPClient.get
   │  Alamofire.request(url).validate().responseData
   │  JSONDecoder().decode(WAQIGeoFeedResponse.self, from: data)
   │  returns WAQIGeoFeedResponse (DTO)
   ▼
9. AQIRepository receives DTO
   │  aqi = AQIMapper.toAQIValue(dto)      ← dto.data.aqi (Int)
   │  await aqiCache.insert(aqi, for: coordinate)
   │  return aqi                           ← plain Int (Model)
   ▼
10. MapStore receives aqi: Int?
    │  guard generation == aqiFetchGeneration   ← stale-response guard
    │  dispatch(.aqiFetched(aqi))
    ▼
11. MapStore.dispatch(.aqiFetched)
    │  state.currentAQI = aqi              ← @Published mutated on @MainActor
    ▼
12. SwiftUI re-renders MapView
    │  Text(store.state.currentAQI.map { "\($0)" } ?? "--")
    ▼
    User sees updated AQI badge
```

---

## Full Data Flow Example — "User presses Book, Screen 3 opens"

```
1. MapView — user taps V button (state = .book)
   │  coordinator.push(.bookingConfirm)
   ▼
2. AppCoordinator appends .bookingConfirm to NavigationPath
   │  RootView builds BookingConfirmRouteView
   │  AppContainer.makeBookingConfirmStore(pinA:pinB:)
   ▼
3. BookingConfirmView.onAppear
   │  store.dispatch(.appeared)
   ▼
4. BookingConfirmStore.dispatch(.appeared)
   │  await bookingRepository.createBooking(pinA:pinB:)
   ▼
5. BookingRepository.createBooking
   │  request = PostBooksRequest(a: BookLocationDTO(…), b: BookLocationDTO(…))
   │  await bookingService.createBooking(request)
   ▼
6. MockBookingService.createBooking
   │  loads MockBookings.json (or generates response)
   │  returns PostBooksResponse { id, a, b, price: 10000 }
   ▼
7. BookingRepository receives PostBooksResponse (DTO)
   │  record = BookingMapper.toDomain(response)  →  BookingRecord (Model)
   │  return record
   ▼
8. BookingConfirmStore receives BookingRecord
   │  dispatch(.bookingCreated(record))
   │  state.bookingRecord = record          ← @Published
   ▼
9. BookingConfirmView re-renders
   │  Shows: A name + AQI, B name + AQI, price
   ▼
   User sees confirmed booking
```

---

## Dependency Direction Summary

```
AppContainer
    │
    │  creates and injects into
    ▼
Coordinator ──► ViewModel ──► Repository Protocol
                                    │
                            Repository Impl
                                    │
                              Service Protocol
                                    │
                         Real Service ──► AlamofireHTTPClient ──► API
                         Mock Service ──► JSON bundle file

Models (plain structs) ──── used by all layers above ────
```

**Nothing flows upward.** Services do not know about Repositories. Repositories do not know about ViewModels. ViewModels do not know about Views (only Views observe ViewModels).

---

## Mock vs Real — One Line Switch

```swift
// MVLAirQualityBookingApp.swift
let container = AppContainer(mode: .real)   // ← change to .mock for full offline
```

Everything below AppContainer automatically uses the matching implementation. Zero changes to ViewModels, Repositories, Views, or Coordinator.

```
mode: .real                         mode: .mock
────────────────────────────────    ────────────────────────────────
RealAQIService  → WAQI API         MockAQIService  → deterministic value
RealGeocodingService → BigDataCloud MockGeocodingService → MockGeocodingResponse.json
MockBookingService (no backend)     MockBookingService → MockBookings.json
```
