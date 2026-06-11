# MVL Air Quality Booking — iOS Assignment

**Candidate:** Alok Tiwari | **Role:** Senior iOS Engineer (Permanent)  
**Stack:** Swift 6 · SwiftUI · Tuist · Alamofire · MapKit · MVVM + Coordinator

---

## Quick Start

```bash
cd MVLAirQualityBooking
tuist install && tuist generate
open MVLAirQualityBooking.xcworkspace
```

> If Tuist says "Manifest not found", you are one folder too deep — run `cd ..` first.

1. Copy `Configurations/Secrets.xcconfig.template` → `Secrets.xcconfig`
2. Set `WAQI_API_TOKEN` (or leave `demo` in `Debug.xcconfig` for limited live data)
3. Build & run on simulator or device

| Mode | Set in `MVLAirQualityBookingApp.swift` | AQI / Geocode | Booking |
|------|----------------------------------------|---------------|---------|
| `.real` (default) | `AppContainer(mode: .real)` | Live — Alamofire | Mock (no backend per spec) |
| `.mock` | `AppContainer(mode: .mock)` | Mock — JSON files | Mock — JSON files |

---

## Tech Stack

| Concern | Choice | Notes |
|---------|--------|-------|
| Language | Swift 6 | |
| UI | SwiftUI — programmatic only | No storyboards / xibs |
| Project | Tuist | `Project.swift` + `Tuist/Package.swift` |
| Maps | MapKit (`MKMapView` via `UIViewRepresentable`) | Center-pin drag; spec permits MapKit for SwiftUI |
| HTTP | Alamofire 5.10.2 | `AlamofireHTTPClient` wraps Alamofire in async/await |
| State | `ObservableObject` + `@Published` Store per screen | Unidirectional — not TCA |
| DI | `AppContainer` constructor injection | No Swinject / Factory |
| AQI | WAQI geo feed (`aqicn.org`) | Token via xcconfig → Info.plist → `AppConfig` |
| Geocoding | BigDataCloud reverse-geocode (`api-bdc.net`) | Top-2 `administrative` entries by highest `order`, displayed general → specific |

---

## APIs Used

### Air Quality — WAQI Geolocalized Feed
**Docs:** https://aqicn.org/json-api/doc/#api-Geolocalized_Feed-GetGeolocFeed  
**Endpoint:** `GET https://api.waqi.info/feed/geo:{lat};{lng}/?token={token}`  
**Used in:** `Infrastructure/Services/AQI/RealAQIService.swift`  
**Response field used:** `data.aqi` (Int) — the real-time AQI index  
**Note:** URL built as a raw string — `URLComponents` would percent-encode the required `:` and `;` characters.

### Location / Address — BigDataCloud Reverse Geocode
**Docs:** https://www.bigdatacloud.com/geocoding-apis/free-reverse-geocode-to-city-api  
**Endpoint:** `GET https://api-bdc.net/data/reverse-geocode-client?latitude=&longitude=&localityLanguage=en`  
**Used in:** `Infrastructure/Services/Geocoding/RealGeocodingService.swift`  
**Response field used:** `localityInfo.administrative` — take the two entries with the **highest `order`** values, then display them in **ascending order** (general area first, specific area second)  
**Example:** orders [2 South Korea, 3 Seoul, 4 Seocho District, 5 Yangjae 2(i)-dong] → **"Seocho District, Yangjae 2(i)-dong"**  
**No API key required** — free client-side endpoint.

---

## Architecture

**Pattern: MVVM + Coordinator + Repository + Network Layer + AppContainer DI**  
No UseCase layer — ViewModel (Store) calls Repository directly. No external DI library — AppContainer is manual constructor injection.

### Layer Overview

```
MVLAirQualityBookingApp  (@main)
        │
        ▼
AppContainer(mode: .real / .mock)   ← DI composition root — no library, plain constructor injection
   ├── Network Layer:  AlamofireHTTPClient  (HTTPClientProtocol)
   ├── Services:       RealAQIService       ──────────► WAQI API  (aqicn.org)
   │                   RealGeocodingService ──────────► BigDataCloud  (api-bdc.net)
   │                   MockBookingService   ──────────► MockBookings.json
   ├── Repositories:   AQIRepository · GeocodingRepository · BookingRepository
   │                   (constructor-injected with service + optional cache)
   ├── Cache:          AQICache (actor · 5 min TTL) · LocationCache (actor · FIFO 50)
   └── all injected into ↓
        AppCoordinator  (Coordinator)
   ├── NavigationPath + AppRoute enum
   ├── MapStore              ← long-lived ViewModel
   ├── BookingHistoryStore   ← long-lived ViewModel
   └── per-screen ViewModels created on push via AppContainer factory methods
```

### Data Flow per Screen (MVVM + Unidirectional)

```
View  ──dispatch(Action)──►  Store/ViewModel  ──await──►  Repository  ──await──►  Service/HTTP
 ▲                                 │
 └────────── @Published State ◄────┘
```

- **View** — SwiftUI, reads `store.state`, calls `store.dispatch(...)` only. Never mutates state directly.
- **Store / ViewModel** — `@MainActor ObservableObject`. Owns `State` struct + `Action` enum + `dispatch()`. Runs async tasks, cancels stale ones. No business logic beyond coordinating calls.
- **Repository** — protocol + implementation. Abstracts network + cache. Called with `async throws` — no callbacks, no Combine.
- **Network Layer** — `HTTPClientProtocol` / `AlamofireHTTPClient`. Generic `get<T: Decodable>()` with async/await. All JSON decoding here.
- **Coordinator** — `AppCoordinator` owns `NavigationPath`. Views never push/pop directly. Screen 3 back overrides to call `resetToMap()`.
- **AppContainer** — single `init(mode: .real / .mock)`. Creates every concrete type. Injects into stores via constructors. One line to swap mock ↔ real.

### ViewModel (Store) — Unidirectional Action/State

Every screen has three value types:

| Type | Role |
|------|------|
| `*State` | Equatable struct — single source of truth for this screen's UI |
| `*Action` | Enum of every event the view can send (tap, text, lifecycle) |
| `*Store` | `@MainActor` ViewModel; `dispatch(_:)` is the only mutation entry point |

No TCA. No UseCase classes. View → dispatch → Store → Repository → HTTP, state flows back via `@Published`.

### Navigation

- `NavigationStack` + typed `AppRoute` enum
- `AppCoordinator` owns `NavigationPath` — views never touch it directly
- Back behaviour:
  - Screens 2, 4, 5 — **native iOS back** (NavigationStack pops automatically; no custom override needed)
  - Screen 3 — **custom back only** (`coordinator.resetToMap()` + edge-swipe disabled) because it must reset map state

```
Map ──filled label──► Screen 2 LocationDetail ──back/V──► Map
Map ──empty label───► Screen 5 CachedLocations ──select/back──► Map
Map ──Book──────────► Screen 3 BookingConfirm ──V──► Screen 4 BookingHistory ──row tap──► Map
                              └── back ──► Map (reset)
```

---

## Project Structure

```
MVLAirQualityBooking/Sources/
│
├── MVLAirQualityBookingApp.swift       @main · AppContainer + coordinator bootstrap
├── DI/AppContainer.swift               DI root — no library · mock/real wiring · ViewModel factories
│
├── Models/  (Domain/Entities)          plain Swift structs — no framework imports
│   Coordinate · LocationPin · GeocodedAddress · BookingRecord
│
├── Repository Protocols/  (Domain/Repositories)
│   AQIRepositoryProtocol · GeocodingRepositoryProtocol · BookingRepositoryProtocol
│
├── Repositories/  (Data/Repositories) concrete implementations + DTO→Model mappers
│   ├── Mappers/   AQIMapper · GeocodingMapper · BookingMapper
│   └── AQIRepository · GeocodingRepository · BookingRepository
│
├── Network Layer/  (Infrastructure)
│   ├── Config/AppConfig.swift          WAQI token from Info.plist
│   ├── Network/  HTTPClientProtocol · AlamofireHTTPClient
│   ├── Cache/    AQICache (actor · 5min TTL) · LocationCache (actor · FIFO 50)
│   └── Services/
│       ├── AQI/        AQIServiceProtocol · RealAQIService · MockAQIService · WAQIResponseDTO
│       ├── Geocoding/  GeocodingServiceProtocol · RealGeocodingService · MockGeocodingService · BigDataCloudResponseDTO
│       └── Booking/    BookingServiceProtocol · MockBookingService · RealBookingService (stub)
│
└── Presentation/  (MVVM + Coordinator)
    ├── DesignSystem.swift              all color · font · spacing tokens
    ├── DesignComponents.swift          shared UI components
    ├── Coordinator/  AppCoordinator · AppRoute · RootView
    └── Screens/
        ├── Map/             Screen 1 — MapView (View) · MapStore (ViewModel)
        ├── LocationDetail/  Screen 2 — LocationDetailView · LocationDetailStore
        ├── BookingConfirm/  Screen 3 — BookingConfirmView · BookingConfirmStore
        ├── BookingHistory/  Screen 4 — BookingHistoryView · BookingHistoryStore
        └── CachedLocations/ Screen 5 — CachedLocationsView · CachedLocationsStore

MVLAirQualityBooking/Resources/
└── MockData/
    ├── MockBookings.json               Exact GET /books spec JSON (Korean names · 2 records)
    └── MockGeocodingResponse.json      Exact spec localityInfo block (Seocho District · Yangjae 2(i)-dong)
```

---

## All 5 Screens

| Screen | Code Files | Key Requirements | Implemented |
|--------|-----------|-----------------|-------------|
| **Screen 1 Map** | `Screens/Map/` | Full-screen MapKit · center pin · AQI top-right updates on drag · Set A → Set B → Book flow · filled label → Screen 2 · empty label → Screen 5 | ✅ 500ms debounce · task cancel · generation counter · GPS on first open |
| **Screen 2 Location Detail** | `Screens/LocationDetail/` | Show location + AQI · optional nickname (max 20 chars) · label shows nickname on return | ✅ `displayName` computed prop · 32pt field-to-button spacing |
| **Screen 3 Booking Confirm** | `Screens/BookingConfirm/` | POST `/books` on appear · body `{a,b}` with lat/lng/aqi/name · show A, B, price · V → Screen 4 · Back → reset map | ✅ Idempotent `appeared` guard · edge-swipe disabled · `resetToMap()` on back |
| **Screen 4 History** | `Screens/BookingHistory/` | GET `/books?year=&month=` · total count + price · list rows show name/AQI/price per record · row tap → prefill map | ✅ Current calendar month · session booking at top · AQI + price shown per row |
| **Screen 5 Cached Locations** | `Screens/CachedLocations/` | Session-cached pins list · select → apply slot + re-fetch AQI · back preserves A/B | ✅ FIFO 50-entry cap · divider-separated rows |

---

## API, Networking & Mocking

### HTTP Layer

```
HTTPClientProtocol
  └── AlamofireHTTPClient  — GET + JSON decode · status 200-299 validation · async/await
```

`HTTPClientProtocol` currently defines only `get<T>()`. Adding `post<T>()` and wiring `RealBookingService` in `AppContainer` is a self-contained 3-file change when a backend exists.

### Mock Strategy

- **Boundary:** `AppContainer.init(mode:)` is the only file that references concrete service types.
- **All other layers** (repositories, stores, views) depend only on protocols from `Domain/`.
- **Mock data lives in JSON files** (`Resources/MockData/`) — exact verbatim spec JSON, loaded at runtime. No inline Swift objects.
- `MockBookingService` loads `MockBookings.json`, generates unique booking IDs (`BK-UUID`), simulates 0.5s latency, and prepends session bookings to the GET history list.
- `MockGeocodingService` loads `MockGeocodingResponse.json` — the exact Korean `localityInfo` from the spec.

### API Contracts

**WAQI** `GET https://api.waqi.info/feed/geo:{lat};{lng}/?token=…`  
Raw URL string — do not use `URLComponents` (it escapes `:` and `;` in the path).

**BigDataCloud** `GET …/reverse-geocode-client?latitude=&longitude=&localityLanguage=en`  
Address = take top-2 `localityInfo.administrative` entries by **highest `order`**, then join in **ascending order** (general → specific), e.g. `"Seocho District, Yangjae 2(i)-dong"`.

**POST `/books`** (mock — production-shaped contract)
```json
// Request body
{
  "a": { "latitude": 36.564, "longitude": 127.001, "aqi": 30, "name": "서울 A 위치" },
  "b": { "latitude": 36.567, "longitude": 127,     "aqi": 40, "name": "서울 B 위치" }
}

// Response body (id field included per spec note)
{
  "id": "BK-XXXXXXXX",
  "a": { "latitude": 36.564, "longitude": 127.001, "aqi": 30, "name": "서울 A 위치" },
  "b": { "latitude": 36.567, "longitude": 127,     "aqi": 40, "name": "서울 B 위치" },
  "price": 10000
}
```

**GET `/books?year=2020&month=11`** (mock) — 2 seed records from `MockBookings.json` + session bookings prepended.
```json
[
  {
    "a": { "latitude": 36.564, "longitude": 127.001, "aqi": 30, "name": "서울 A 위치" },
    "b": { "latitude": 36.567, "longitude": 127,     "aqi": 40, "name": "서울 B 위치" },
    "price": 10000
  },
  {
    "a": { "latitude": 36.577, "longitude": 127.033, "aqi": 50, "name": "서울 C 위치" },
    "b": { "latitude": 36.567, "longitude": 127,     "aqi": 60, "name": "서울 D 위치" },
    "price": 20000
  }
]
```

### Caching

| Cache | Type | Key | Eviction |
|-------|------|-----|----------|
| `AQICache` | Swift actor | Coordinate rounded to 3 decimal places | 5-minute TTL on access |
| `LocationCache` | Swift actor | `"lat3dp,lng3dp"` string | FIFO at 50 entries; session-only |

**Map debounce:** `scheduleAQIFetch` cancels the prior `Task`, sleeps 500ms, then fetches. A generation counter ensures stale responses arriving after a newer fetch are silently discarded.

---

## Design System

All colours, fonts, spacing, and corner radii live exclusively in `DesignSystem.swift`. No raw literals exist in any view file.

### Colours
`yellow (#FFC400)` · `labelBg (#F2F5F7)` · `aqiLabelColor (#67696A)` · `screenBg (white)` · `fieldBorder (#D1D5DB)` · `headerDividerColor (#E8EBED)` · `historySummaryLabelColor (#7C7E80)` · `secondaryLabel`

### Typography

| Token | Size / Weight | Used for |
|-------|--------------|---------|
| `titleFont()` | 20pt bold | Map A/B label letter · V button text |
| `locationHeaderFont()` | 24pt bold | A/B section header in Screens 2 & 3 |
| `metadataLabelFont()` | 16pt bold | "aqi" / "nickname" labels (gray) |
| `metadataValueFont()` | 18pt bold | AQI value · nickname value · price value |
| `historyListFont()` | 18pt bold | History pair rows · cached location rows |
| `historyPriceFont()` | 15pt semibold | Per-record price in Screen 4 rows |
| `historySummaryLabelFont()` | 18pt bold | "Total Count" / "Total Price" |
| `historySummaryValueFont()` | 24pt bold | Count and price totals |
| `bodyFont()` | 14pt regular | "price" label · empty-state text |
| `backButtonFont()` | 17pt semibold | Back button chevron |

### Key Layout Tokens
`cornerRadius: 8` · `fieldCornerRadius: 4` · `screenHPad: 20` · `detailIndent: 32` · `metadataLabelWidth: 110` · `fieldToButtonSpacing: 32` · `historyRowVPad: 12` · `historyRowInnerSpacing: 4` · `aqiPillHPad/VPad/TopPad` · `emptyStateVPad: 48` · `sectionVPad: 16`

### Notable UI Decisions
- **AQI overlay** — floats over the full-screen map as an `.ultraThinMaterial` pill; no white bar cuts the map.
- **`LocationMetadataRow`** — fixed 110pt label column; value starts at a consistent position regardless of screen width.
- **`MapRepresentable`** — `UIViewRepresentable` wrapping `MKMapView`. Required because SwiftUI's `Map` API does not expose `regionDidChangeAnimated` delegate needed for center-pin drag.
- **Back buttons** — Screens 2, 4, 5 use the native iOS back. Screen 3 overrides with a custom back that calls `resetToMap()` and disables edge-swipe.
- **Screen 4 rows** — each row shows name + AQI for both A and B, plus the price for that booking (not just names).

---

## Interview — Evaluation Criteria

### 1. API Implementation Accuracy

| Check | Status |
|-------|--------|
| Correct HTTP methods (GET / POST) | ✅ `BookingServiceProtocol` defines POST for create, GET for history |
| Endpoints match spec (`POST /books`, `GET /books`) | ✅ Correct paths and verbs in DTOs |
| Request body correct | ✅ `{ a: {lat,lng,aqi,name}, b: {…} }` with Korean names in mock |
| Network layer supports payloads | ✅ Alamofire; POST body ready once `RealBookingService` is wired |
| UI reflects API response dynamically | ✅ Price, ID, A/B data read from response object — never hardcoded in views |
| Static in-memory data only | ✅ Not the case — session history grows; AQI/geocoding are live |

**The gap:** `RealBookingService` is a stub because no backend exists per the assignment spec. `MockBookingService` satisfies the same `BookingServiceProtocol` contract.  
**Prepared answer:** *"The contract is fully defined — same DTOs, same endpoint paths. Swapping mock for real is one line in `AppContainer`. The shape is already correct; this is a deliberate scope boundary, not a shortcut."*

---

### 2. Dynamic Data Validation

- **AQI** — live from WAQI (`aqicn.org`); updates on every map drag (500ms debounce, task cancel, generation guard)
- **Address** — live from BigDataCloud (`api-bdc.net`); fetched concurrently with AQI on Set A / Set B
- **Price** — read from `bookingRecord.price` in the response; view never sets a literal
- **History** — calls `bookingRepository.fetchBookings(year:month:)` on every appear with the real calendar month

---

### 3. Dependency Injection

- `AppContainer(mode:)` is the single composition root — creates every concrete type
- Constructor injection flows: `AppContainer → Repositories → Services → HTTPClient`; `AppContainer → Stores → Repositories`
- `LocationCache` is one shared actor instance injected into both `AQIRepository` and `MapStore`
- Mode switch is a single enum — partial DI is structurally impossible

---

### 4. Mock vs Real Separation

- Mock types live only in `Infrastructure/Services/*/Mock*.swift`
- Mock data lives in `Resources/MockData/*.json` — verbatim spec JSON
- Models, Repositories, ViewModels, and Views have zero reference to any mock type
- Mocks run in **full app runtime** (not test-only): `AppContainer(mode: .mock)` → complete offline demo
- `AppContainer.swift` is the only file that imports a concrete service class

---

### 5. Functional Correctness

- All 5 screens implemented end-to-end: View → ViewModel (Store) → Repository → Network
- Map stable via `MKMapView` UIKit bridge (not SwiftUI `Map` API)
- A/B labels show `displayName` — nickname if set, geocoded address otherwise
- State machine in `MapStore` ViewModel: `idle → settingA → settingB → readyToBook`; `BookingConfirmStore` has idempotent `appeared` guard against double-POST
- Confirm Back → `coordinator.resetToMap()` clears map state; edge-swipe disabled on that screen
- Address name order: select top-2 by highest `order`, display in ascending order (general → specific)
- No UseCase layer — ViewModel calls Repository directly (no over-engineering)

---

### 6. Requirement Compliance

- **Alamofire** ✅ — `Tuist/Package.swift` SPM dependency
- **Tuist** ✅ — `Project.swift` + `Tuist.swift`; no `.pbxproj` merge conflicts
- **Programmatic SwiftUI** ✅ — no storyboards, no xibs
- **API keys outside source** ✅ — `xcconfig → Info.plist → AppConfig`; `Secrets.xcconfig` gitignored
- **All 5 screens** ✅
- **WAQI AQI API** ✅ — `RealAQIService` → `https://api.waqi.info/feed/geo:{lat};{lng}/`
- **BigDataCloud Geocoding API** ✅ — `RealGeocodingService` → `https://api-bdc.net/data/reverse-geocode-client`

---

### 7. Demo Script (Recruiter Video)

1. Launch — location permission prompt appears immediately
2. Drag map → AQI badge updates after ~500ms
3. Set A → live address + AQI fetched concurrently
4. Set B → same, independently
5. Tap filled label → Screen 2; enter nickname; return — label shows nickname
6. Book → Screen 3 — price and A/B from mock POST response
7. Confirm V → Screen 4 — your booking at top of list; each row shows A name/AQI, B name/AQI, price
8. Tap history row → map prefills A/B; tap Book again
9. Confirm Back → A/B cleared; edge swipe blocked
10. Tap empty label → Screen 5 (cache list); select → slot applied

---

## Architecture Questions — Prepared Answers

**Q: Walk me through what happens when the user drags the map.**

> `MKMapView` delegate fires `regionDidChangeAnimated` → `MapRepresentable.onRegionChanged(center)` → `MapStore.dispatch(.mapMoved(center))` → `scheduleAQIFetch`: cancel prior `Task`, sleep 500ms → `aqiRepository.fetchAQI(coordinate)` → `AQICache` check (3dp key, 5min TTL) → on miss: `RealAQIService` → `AlamofireHTTPClient` GET WAQI → decode → generation check → `state.currentAQI` updated → SwiftUI re-renders badge.

**Q: How does address name construction work?**

> `RealGeocodingService` calls BigDataCloud with lat/lng. The response has `localityInfo.administrative` — an array with `order` and `name` per entry. `GeocodingMapper` sorts by `order` descending to find the two most-local entries, then re-sorts those two ascending so the outer (more general) area comes first. Example from spec: orders [2,3,4,5] → take [4,5] → display as "Seocho District, Yangjae 2(i)-dong".

**Q: How does mock/real switching work?**

> One line in `MVLAirQualityBookingApp.swift`. `AppContainer.init(mode:)` selects concrete implementations. Everything downstream — repositories, stores, views — depends only on protocols and sees no difference.

**Q: How would you add a real booking backend?**

> Three files only: (1) Add `post<T>()` to `HTTPClientProtocol` and implement in `AlamofireHTTPClient`. (2) Implement `RealBookingService` using the existing `PostBooksRequest`/`PostBooksResponse` DTOs. (3) In `AppContainer(mode: .real)`, replace `MockBookingService()` with `RealBookingService(httpClient: httpClient)`. Zero changes to repositories, stores, or views.

---

## Decisions & Tradeoffs

| Decision | Reasoning |
|----------|-----------|
| MapKit not Google Maps | Full delegate access via `UIViewRepresentable`; spec permits it for SwiftUI; swap is one file |
| MVVM Store not TCA | Unidirectional guarantee without ComposableArchitecture dependency; no UseCase layer needed |
| Manual DI (AppContainer) | No Swinject/Factory library; plain constructor injection; typed and testable |
| Session cache not CoreData | Spec requires session-only; actor-based in-memory is sufficient |
| Stores on coordinator | `MapStore` and `BookingHistoryStore` survive navigation without recreation |
| Booking mocked in `.real` | No backend per spec; contract is production-shaped; swap is isolated to `AppContainer` |
| Mock data in JSON files | Verbatim spec JSON; Korean names preserved; no translation in Swift objects |
| Address order ascending | Spec example "Seocho District, Yangjae 2(i)-dong" shows general → specific (ascending by `order`) |

---

## Submission Checklist

- [x] All 5 screens + flows end-to-end
- [x] Alamofire for real HTTP (AQI + geocoding via WAQI and BigDataCloud)
- [x] Programmatic SwiftUI — no storyboards
- [x] Mock/real switch without polluting business logic
- [x] Mock data as JSON files (`MockBookings.json`, `MockGeocodingResponse.json`) — exact spec JSON
- [x] MVVM + Coordinator + Repository + Network Layer + AppContainer DI (no UseCase, no DI library)
- [x] Unidirectional Store per screen
- [x] 3dp coordinate caching (AQI 5min TTL · location FIFO 50)
- [x] API keys outside Swift source (xcconfig → Info.plist)
- [x] Debounced map AQI + task cancellation + generation counter
- [x] Address name: top-2 by highest order, displayed general → specific
- [x] Korean names in mock data (no translation)
- [x] Screen 4 rows show name + AQI + price per record
- [x] Design system — fully tokenised, no raw literals in views
- [ ] Reviewer WAQI token in `Secrets.xcconfig` (required for live AQI demo)
