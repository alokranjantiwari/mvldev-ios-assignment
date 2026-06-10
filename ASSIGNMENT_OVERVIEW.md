# MVL Air Quality Booking — iOS Assignment

**Candidate:** Alok Tiwari | **Role:** Senior iOS Engineer (Permanent)  
**Stack:** Swift 6 · SwiftUI · Tuist · Alamofire · MapKit · Clean Architecture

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
| `.mock` | `AppContainer(mode: .mock)` | Mock | Mock — full offline demo |

---

## Tech Stack

| Concern | Choice | Notes |
|---------|--------|-------|
| Language | Swift 6 | |
| UI | SwiftUI — programmatic only | No storyboards / xibs |
| Project | Tuist | `Project.swift` + `Tuist/Package.swift` |
| Maps | MapKit (`MKMapView` via `UIViewRepresentable`) | Center-pin drag; spec permits MapKit |
| HTTP | Alamofire 5.10.2 | `AlamofireHTTPClient` wraps Alamofire in async/await |
| State | `ObservableObject` + `@Published` Store per screen | Unidirectional — not TCA |
| DI | `AppContainer` constructor injection | No Swinject / Factory |
| AQI | WAQI geo feed | Token via xcconfig → Info.plist → `AppConfig` |
| Geocoding | BigDataCloud reverse-geocode | Top-2 `administrative` names by `order` DESC |

---

## Architecture

### Layer Diagram

```
MVLAirQualityBookingApp  (@main)
        │
        ▼
AppContainer(mode: .real / .mock)          ← single composition root
   ├── AlamofireHTTPClient
   ├── RealAQIService          ──────────► WAQI API
   ├── RealGeocodingService    ──────────► BigDataCloud
   ├── MockBookingService                  (no backend per assignment)
   ├── AQICache  (actor · 5 min TTL)
   ├── LocationCache  (actor · FIFO 50)
   └── Repositories  (AQI / Geocoding / Booking)
              │  constructor-injected into ↓
        AppCoordinator
   ├── NavigationPath + AppRoute enum
   ├── MapStore  (long-lived — never recreated)
   ├── BookingHistoryStore  (long-lived)
   └── per-screen stores created on push

Each screen:
  View ──dispatch(Action)──► Store ──► Repository ──► Service ──► HTTP
   ▲                           │
   └──────── State ◄───────────┘
```

**Dependency rule (enforced at compile time):**  
`Domain` has zero imports from `Infrastructure` or `Presentation`.  
`Presentation` imports only `Domain` protocols — never a concrete service or mock.

### State Management — Unidirectional Store

Every screen owns exactly three types:

| Type | Role |
|------|------|
| `*State` | Equatable value snapshot — the only source of truth for that screen |
| `*Action` | Events dispatched by the view (tap, text change, lifecycle) |
| `*Store` | `@MainActor` class; `dispatch(_:)` mutates state and runs async work |

Views call `store.dispatch(...)` only. No view mutates state directly.  
This is the same principle as TCA (single reducer path, predictable updates) without the ComposableArchitecture dependency.

### Navigation

- `NavigationStack` + typed `AppRoute` enum
- `AppCoordinator` owns `NavigationPath` — views never touch it directly
- Back behaviour:
  - Screens 2, 4, 5 — **native iOS back** (NavigationStack pops automatically; no custom override needed)
  - Screen 3 — **custom back only** (`coordinator.resetToMap()` + edge-swipe disabled) because it must reset map state

```
Map ──filled label──► LocationDetail ──back/V──► Map
Map ──empty label───► CachedLocations ──select/back──► Map
Map ──Book──────────► BookingConfirm ──V──► BookingHistory ──row tap──► Map
                              └── back ──► Map (reset)
```

---

## Project Structure

```
MVLAirQualityBooking/Sources/
│
├── MVLAirQualityBookingApp.swift       @main · AppContainer + coordinator bootstrap
├── DI/AppContainer.swift               mock/real wiring · store factories
│
├── Domain/                             pure models & protocols — no UI, no HTTP
│   ├── Entities/  Coordinate · LocationPin · GeocodedAddress · BookingRecord
│   └── Repositories/  AQIRepositoryProtocol · GeocodingRepositoryProtocol · BookingRepositoryProtocol
│
├── Data/                               repositories + DTO mapping
│   ├── Mappers/   AQIMapper · GeocodingMapper · BookingMapper
│   └── Repositories/  AQIRepository · GeocodingRepository · BookingRepository
│
├── Infrastructure/                     network · cache · service implementations · DTOs
│   ├── Config/AppConfig.swift          WAQI token from Info.plist
│   ├── Network/  HTTPClient (protocol) · AlamofireHTTPClient
│   ├── Cache/    AQICache (actor) · LocationCache (actor)
│   └── Services/
│       ├── AQI/        AQIServiceProtocol · RealAQIService · MockAQIService · WAQIResponseDTO
│       ├── Geocoding/  GeocodingServiceProtocol · RealGeocodingService · MockGeocodingService · BigDataCloudResponseDTO
│       └── Booking/    BookingServiceProtocol · MockBookingService · RealBookingService (stub)
│
└── Presentation/
    ├── DesignSystem.swift              all color · font · spacing tokens
    ├── DesignComponents.swift          PrimaryVButton · LocationMetadataRow · BookingSummaryLocationSection · BookingHistoryPairRow
    ├── Coordinator/  AppCoordinator · AppRoute · RootView
    └── Screens/
        ├── Map/             MapView · MapStore · MapRepresentable (UIKit bridge)
        ├── LocationDetail/  LocationDetailView · LocationDetailStore
        ├── BookingConfirm/  BookingConfirmView · BookingConfirmStore
        ├── BookingHistory/  BookingHistoryView · BookingHistoryStore
        └── CachedLocations/ CachedLocationsView · CachedLocationsStore
```

---

## All 5 Screens

| Screen | Key Requirements | Implemented |
|--------|-----------------|-------------|
| **1 Map** | Full-screen MapKit · center pin · AQI top-right updates on drag · Set A → Set B → Book flow · filled label → Screen 2 · empty label → Screen 5 | ✅ 500ms debounce · task cancel · generation counter · GPS on first open |
| **2 Location Detail** | Show location + AQI · optional nickname (max 20 chars) · label shows nickname on return | ✅ `displayName` computed prop · 32pt field-to-button spacing |
| **3 Booking Confirm** | POST `/books` on appear · body `{a,b}` with lat/lng/aqi/name · show A, B, price · V → Screen 4 · Back → reset map | ✅ Idempotent `appeared` guard · edge-swipe disabled · `resetToMap()` on back |
| **4 History** | GET `/books?year=&month=` · total count + price · list A/B pairs · row tap → prefill map | ✅ Current calendar month · session booking at top |
| **5 Cached Locations** | Session-cached pins list · select → apply slot + re-fetch AQI · back preserves A/B | ✅ FIFO 50-entry cap · divider-separated rows |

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
- **Mocks run at app runtime**, not just in tests — `AppContainer(mode: .mock)` gives a full offline demo.
- `MockBookingService` generates unique booking IDs (`BK-UUID`), simulates 0.5s latency, and prepends session bookings to the GET history list.

### API Contracts

**WAQI** `GET https://api.waqi.info/feed/geo:{lat};{lng}/?token=…`  
Raw URL string — do not use `URLComponents` (it escapes `:` and `;` in the path).

**BigDataCloud** `GET …/reverse-geocode-client?latitude=&longitude=`  
Address = top-2 `localityInfo.administrative` entries sorted by `order` DESC, joined `", "`.

**POST `/books`** (mock — production-shaped contract)
```json
Request:  { "a": { "latitude", "longitude", "aqi", "name" }, "b": { … } }
Response: { "id": "BK-…", "a": {…}, "b": {…}, "price": 10000 }
```

**GET `/books?year=2025&month=6`** (mock) — array of same shape; 3 seed records + session bookings.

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
| `metadataLabelFont()` | 16pt **bold** | "aqi" / "nickname" labels (gray) |
| `metadataValueFont()` | 18pt bold | AQI value · nickname value · price value |
| `historyListFont()` | 18pt bold | History pair rows · cached location rows |
| `historySummaryLabelFont()` | 18pt bold | "Total Count" / "Total Price" |
| `historySummaryValueFont()` | 24pt bold | Count and price totals |
| `bodyFont()` | 14pt regular | "price" label · empty-state text |
| `backButtonFont()` | 17pt semibold | Back button chevron |

### Key Layout Tokens
`cornerRadius: 8` · `fieldCornerRadius: 4` · `screenHPad: 20` · `detailIndent: 32` · `metadataLabelWidth: 110` (fixed column so label value sits close, not pushed to screen edge) · `fieldToButtonSpacing: 32` · `aqiPillHPad/VPad/TopPad` · `mapLabelLetterSpacing` · `emptyStateVPad: 48` · `sectionVPad: 16`

### Notable UI Decisions
- **AQI overlay** — floats over the full-screen map as an `.ultraThinMaterial` pill; no white bar cuts the map.
- **`LocationMetadataRow`** — fixed 110pt label column; value starts at a consistent position regardless of screen width. Previously used `Spacer` which pushed the value to the far right edge.
- **`MapRepresentable`** — `UIViewRepresentable` wrapping `MKMapView`. Required because SwiftUI's `Map` API does not expose `regionDidChangeAnimated` delegate needed for center-pin drag.
- **Back buttons** — Screens 2, 4, 5 use the native iOS back (NavigationStack pops automatically). Screen 3 overrides with a custom back that calls `resetToMap()` and disables edge-swipe.

---

## Interview — Evaluation Criteria

### 1. API Implementation Accuracy

| Check | Status |
|-------|--------|
| Correct HTTP methods (GET / POST) | ✅ `BookingServiceProtocol` defines POST for create, GET for history |
| Endpoints match spec (`POST /books`, `GET /books`) | ✅ Correct paths and verbs in DTOs |
| Request body correct | ✅ `{ a: {lat,lng,aqi,name}, b: {…} }` |
| Network layer supports payloads | ✅ Alamofire; POST body ready once `RealBookingService` is wired |
| UI reflects API response dynamically | ✅ Price, ID, A/B data read from response object — never hardcoded in views |
| Static in-memory data only | ✅ Not the case — session history grows; AQI/geocoding are live |

**The gap:** `RealBookingService` is a stub because no backend exists per the assignment spec. `MockBookingService` satisfies the same `BookingServiceProtocol` contract.  
**Prepared answer:** *"The contract is fully defined — same DTOs, same endpoint paths. Swapping mock for real is one line in `AppContainer`. The shape is already correct; this is a deliberate scope boundary, not a shortcut."*

---

### 2. Dynamic Data Validation

- **AQI** — live from WAQI; updates on every map drag (500ms debounce, task cancel, generation guard)
- **Address** — live from BigDataCloud; fetched concurrently with AQI on Set A / Set B
- **Price** — read from `bookingRecord.price` in the response; view never sets a literal
- **History** — calls `bookingRepository.fetchBookings(year:month:)` on every appear with the real calendar month

**If asked "is the price fixed?":**  
*"Price comes from the mock POST response. The UI reads `booking.price`. In production, the backend computes it. The separation is correct: the UI is price-source-agnostic."*

---

### 3. Dependency Injection

- `AppContainer(mode:)` is the single composition root — creates every concrete type
- Constructor injection flows: `AppContainer → Repositories → Services → HTTPClient`; `AppContainer → Stores → Repositories`
- `LocationCache` is one shared actor instance injected into both `AQIRepository` and `MapStore`
- Mode switch is a single enum — partial DI is structurally impossible

**If asked "why no Swinject/Factory?":**  
*"Manual constructor injection via a typed container is simpler and has zero external dependency at this scope. Protocol boundaries enforce the same testability benefit. Auto-wiring frameworks pay off in larger teams with many more dependencies."*

---

### 4. Mock vs Real Separation

- Mock types live only in `Infrastructure/Services/*/Mock*.swift`
- `Domain/` and `Data/` have zero reference to any mock type — the compiler enforces this
- Mocks run in **full app runtime** (not test-only): `AppContainer(mode: .mock)` → complete offline demo
- `AppContainer.swift` is the only file that imports a concrete service class

**Proof you can give during demo:** grep for `MockBookingService` — it appears only in `AppContainer.swift` and its own file.

---

### 5. Functional Correctness

- All 5 screens implemented end-to-end with correct data flows
- Map stable via `MKMapView` UIKit bridge (not SwiftUI `Map` API)
- A/B labels show `displayName` — nickname if set, geocoded address otherwise, coordinate fallback
- State machine in `MapStore`: `idle → settingA → settingB → readyToBook`; `BookingConfirmStore` has idempotent `appeared` guard against double-POST
- Confirm Back → `coordinator.resetToMap()` clears map state; edge-swipe disabled on that screen

---

### 6. Requirement Compliance

- **Alamofire** ✅ — `Tuist/Package.swift` SPM dependency
- **Tuist** ✅ — `Project.swift` + `Tuist.swift`; no `.pbxproj` merge conflicts
- **Programmatic SwiftUI** ✅ — no storyboards, no xibs
- **API keys outside source** ✅ — `xcconfig → Info.plist → AppConfig`; `Secrets.xcconfig` gitignored
- **All 5 screens** ✅
- **Figma design** ✅ — `#FFC400` V button · fixed metadata label column · AQI floating pill · centered history header · divider-separated cached locations list

**MapKit vs Google Maps — the one flag:**  
*"I used `MKMapView` via `UIViewRepresentable` — this gives full delegate access for drag callbacks and region change events that SwiftUI's `Map` API doesn't expose. If Google Maps SDK is a hard requirement, only `MapRepresentable.swift` changes. All store logic, coordinates, and callbacks are SDK-agnostic."*

---

### 7. Demo Script (Recruiter Video)

1. Launch — location permission prompt appears immediately
2. Drag map → AQI badge updates after ~500ms
3. Set A → live address + AQI fetched concurrently
4. Set B → same, independently
5. Tap filled label → Screen 2; enter nickname; return — label shows nickname
6. Book → Screen 3 — price and A/B from mock POST response
7. Confirm V → Screen 4 — your booking at top of list
8. Tap history row → map prefills A/B; tap Book again
9. Confirm Back → A/B cleared; edge swipe blocked
10. Tap empty label → Screen 5 (cache list); select → slot applied

---

## Architecture Questions — Prepared Answers

**Q: Walk me through what happens when the user drags the map.**

> `MKMapView` delegate fires `regionDidChangeAnimated` → `MapRepresentable.onRegionChanged(center)` → `MapStore.dispatch(.mapMoved(center))` → `scheduleAQIFetch`: cancel prior `Task`, sleep 500ms → `aqiRepository.fetchAQI(coordinate)` → `AQICache` check (3dp key, 5min TTL) → on miss: `RealAQIService` → `AlamofireHTTPClient` GET WAQI → decode → generation check → `state.currentAQI` updated → SwiftUI re-renders badge.

**Q: How does mock/real switching work?**

> One line in `MVLAirQualityBookingApp.swift`. `AppContainer.init(mode:)` selects concrete implementations. Everything downstream — repositories, stores, views — depends only on protocols and sees no difference.

**Q: How do you prevent stale AQI responses from overwriting fresh ones?**

> Two layers: (1) `scheduleAQIFetch` cancels the prior `Task` before creating a new one. (2) A generation counter in `MapStore` — incremented on each fetch dispatch; the result is applied only if the arriving generation matches the current one.

**Q: How is Tuist used here?**

> `Project.swift` declares the app target, source/resource globs, build configurations, and Info.plist keys as Swift code. `Tuist/Package.swift` declares Alamofire as an SPM dependency. `tuist generate` produces the `.xcworkspace`. No `.pbxproj` to merge-conflict. New `.swift` files added under `Sources/` require a `tuist generate` run to appear in the target.

**Q: How would you add a real booking backend?**

> Three files only: (1) Add `post<T>()` to `HTTPClientProtocol` and implement in `AlamofireHTTPClient`. (2) Implement `RealBookingService` using the existing `PostBooksRequest`/`PostBooksResponse` DTOs. (3) In `AppContainer(mode: .real)`, replace `MockBookingService()` with `RealBookingService(httpClient: httpClient)`. Zero changes to repositories, stores, or views.

---

## Decisions & Tradeoffs

| Decision | Reasoning |
|----------|-----------|
| MapKit not Google Maps | Full delegate access via `UIViewRepresentable`; spec permits it; swap is one file |
| Store pattern not TCA | Same unidirectional guarantee; no ComposableArchitecture dependency |
| Manual DI not Swinject | Simpler; typed; zero extra dependency; full testability via protocol boundaries |
| Session cache not CoreData | Spec requires session-only; actor-based in-memory is sufficient |
| Stores on coordinator | `MapStore` and `BookingHistoryStore` survive navigation without recreation |
| Booking mocked in `.real` | No backend per spec; contract is production-shaped; swap is isolated to `AppContainer` |
| Native back on screens 2/4/5 | `coordinator.pop()` = `path.removeLast()` = what NavigationStack does natively; custom override caused intermittent ghost button conflicts |

---

## Submission Checklist

- [x] All 5 screens + flows end-to-end
- [x] Alamofire for real HTTP (AQI + geocoding)
- [x] Programmatic SwiftUI — no storyboards
- [x] Mock/real switch without polluting business logic
- [x] Clean Architecture layers — compiler-enforced dependency rule
- [x] Unidirectional Store per screen
- [x] 3dp coordinate caching (AQI 5min TTL · location FIFO 50)
- [x] API keys outside Swift source (xcconfig → Info.plist)
- [x] Debounced map AQI + task cancellation + generation counter
- [x] Design system — fully tokenised, no raw literals in views
- [x] Figma design matched — metadata label column, AQI pill, native back, centered history header
- [ ] Reviewer WAQI token in `Secrets.xcconfig` (required for live AQI demo)
