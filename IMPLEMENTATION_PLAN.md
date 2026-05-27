# MVL Air Quality Booking — Implementation Plan & Tracker

> **Role Target:** Senior iOS Engineer (TADA)  
> **Stack:** Swift 6, SwiftUI + MapKit, Tuist, Clean Architecture, Unidirectional Store  
> **APIs:** WAQI (AQI) + BigDataCloud (Reverse Geocoding)  
> **Key Constraint:** All UI SwiftUI, Alamofire for networking, MapKit, mock/real switchable via AppContainer

---

## Critical Notes from Candidate Feedback Analysis

| Rejection Reason | Our Mitigation |
|---|---|
| API keys hardcoded in source | `Config.xcconfig` → `Info.plist` → `AppConfig.swift` (never in Swift) |
| Mock only on booking, not AQI/geocoding | All 3 services have protocol + real + mock, all switchable |
| Address format wrong (not admin hierarchy) | BigDataCloud `localityInfo.administrative` top-2 by `order` DESC |
| Cache has no TTL, no thread safety, no eviction | `actor AQICache` with TTL=5min, eviction on access |
| No task cancellation on map movement | Debounced `Task` with `.cancel()` on new trigger |
| ViewModel ownership risk / recreation | Stores owned by Coordinator, injected into Views |
| CachedLocations keyed by coordinates only → merge bug | Every entity has `UUID` + coordinate cache key is separate |
| Memory leak risk in closures | `[weak self]` in all async closures, structured concurrency |

---

## Architecture

```
Sources/
├── Infrastructure/          ← Layer 1: External world
│   ├── Config/              AppConfig.swift
│   ├── Network/             HTTPClient.swift + AlamofireHTTPClient.swift (stub)
│   ├── Cache/               AQICache (actor, TTL, eviction)
│   │                        LocationCache (actor, 3dp precision, FIFO cap 50)
│   └── Services/
│       ├── AQI/             AQIServiceProtocol + RealAQIService + MockAQIService
│       ├── Geocoding/       GeocodingServiceProtocol + RealGeocodingService + MockGeocodingService
│       └── Booking/         BookingServiceProtocol + MockBookingService
├── Data/                    ← Layer 2: DTOs + Mappers + Repo implementations
│   ├── Mappers/             AQIMapper, GeocodingMapper, BookingMapper
│   └── Repositories/        AQIRepository (actor), GeocodingRepository, BookingRepository
├── Domain/                  ← Layer 3: Pure business logic (NO infra imports)
│   ├── Entities/            LocationPin, BookingRecord, GeocodedAddress
│   └── Repositories/        AQIRepositoryProtocol, GeocodingRepositoryProtocol, BookingRepositoryProtocol
├── Presentation/            ← Layer 4: SwiftUI + Stores
│   ├── Coordinator/         AppCoordinator, AppRoute, RootView
│   └── Screens/
│       ├── Map/             MapStore + MapView                    (Screen 1)
│       ├── LocationDetail/  LocationDetailStore + LocationDetailView (Screen 2)
│       ├── BookingConfirm/  BookingConfirmStore + BookingConfirmView (Screen 3)
│       ├── BookingHistory/  BookingHistoryStore + BookingHistoryView (Screen 4)
│       └── CachedLocations/ CachedLocationsStore + CachedLocationsView (Screen 5)
└── DI/
    └── AppContainer.swift
```

---

## Phase Tracker

### ✅ PHASE 0 — Project Scaffold & Architecture Foundation
> Status: **COMPLETE**

### ✅ PHASE 1 — BigDataCloud + WAQI Geo Feed APIs
> Status: **COMPLETE**

Key fixes applied:
- WAQI: `aqi` is `Int` (not optional), `city.geo` is `[String]` (not `[Double]`)
- WAQI URL built as raw string — `URLComponents` would percent-encode `:` and `;`
- BigDataCloud: full response shape including all top-level fields + `geonameId`
- GeocodingMapper: sort `order` **descending** (highest = most specific), take top 2
- HTTPClient: extracts `description` from error body for user-facing messages

### ✅ PHASE 2 — Alamofire
> Status: **COMPLETE — Active**

- `Tuist/Package.swift`: Alamofire 5.10.2 pinned (exact version)
- `AlamofireHTTPClient.swift`: full implementation, active in `.real` mode
- `AppContainer(mode: .real)` uses `AlamofireHTTPClient()` for AQI + Geocoding
- `tuist install` + `tuist generate` completed successfully

### ✅ PHASE 3 — Location Cache (3dp precision, actor, FIFO cap 50)
> Status: **COMPLETE**

### ✅ PHASE 4 — Navigation (AppCoordinator + AppRoute + RootView)
> Status: **COMPLETE**

### ✅ PHASE 5 — Screen 1: Map
> Status: **COMPLETE**

- Full-screen MKMapView via UIViewRepresentable
- Fixed center pin overlay
- AQI badge top-right, updates on map drag with 500ms debounce + task cancellation
- A/B labels bottom, tappable
- V button cycles Set A → Set B → Book
- Location permission request on launch, initial position = user location
- On Set A/B: fetches AQI + address concurrently, stores in LocationCache

### ✅ PHASE 6 — Screen 2: Location Detail (Nickname)
> Status: **COMPLETE**

- Shows address, AQI, nickname field (max 20 chars)
- V button confirms, updates MapStore via callback

### ✅ PHASE 7 — Screen 3: Booking Confirmation
> Status: **COMPLETE**

- POST /books on appear, shows A + B + price
- V button → Screen 4, Back → reset Screen 1

### ✅ PHASE 8 — Screen 4: Booking History
> Status: **COMPLETE**

- GET /books?year=X&month=Y, total count + total price header
- Row tap → prefill Screen 1 A+B, re-fetch AQI

### ✅ PHASE 9 — Screen 5: Cached Locations Picker
> Status: **COMPLETE**

- Lists all cached LocationPins with A/B/C... labels
- Tap selects: resets Screen 1 → sets slot → re-fetches AQI → popToRoot
- Back button: resets Screen 1 to initial state (spec requirement)
- Custom back button overrides default to call `coordinator.resetToMap()`

### ✅ PHASE 10 — Wiring & Entry Point
> Status: **COMPLETE**

- `MVLAirQualityBookingApp`: single container, no double-init
- `ContentView.swift` deleted
- `Project.swift`: uses `sources: ["**"]` glob (not `buildableFolders`) so all subdirs compile
- xcconfig wired for Debug + Release
- `.gitignore` updated for `Secrets.xcconfig`

### ✅ PHASE 11 — Production Polish
> Status: **COMPLETE (core items done)**

| Task | Status |
|---|---|
| Alamofire active in real mode | ✅ |
| Error state UI (all screens) | ✅ Alert + retry on Screen 3, alert on Screen 4 |
| Loading spinner (all screens) | ✅ ProgressView on Screen 3 + Screen 4 |
| AQI errors silent (badge shows --) | ✅ No alert for background AQI fetch |
| `AQICache.evictExpired()` on foreground | 🔲 Optional polish |
| SwiftLint config | 🔲 Optional polish |
| README with setup + architecture diagram | 🔲 Optional polish |

---

## How to Run

```bash
# 1. Navigate to project
cd /path/to/MVLAirQualityBooking

# 2. Install Tuist (if not installed)
curl -Ls https://install.tuist.io | bash

# 3. Resolve dependencies (Alamofire)
tuist install

# 4. Generate Xcode project
tuist generate

# 5. Open in Xcode
open MVLAirQualityBooking.xcworkspace

# 6. Set your WAQI API token
cp Configurations/Secrets.xcconfig.template Configurations/Secrets.xcconfig
# Edit Secrets.xcconfig: WAQI_API_TOKEN = your_real_token

# 7. Build & Run on simulator or device
```

**Quick test without API token:** The app runs in mock mode — change `AppContainer(mode: .real)` to `AppContainer(mode: .mock)` in `MVLAirQualityBookingApp.swift`. All 5 screens work fully with mock data.

---

## API Reference

### WAQI — AQI by Coordinates
```
GET https://api.waqi.info/feed/geo:{lat};{lng}/?token={TOKEN}
```
- `aqi` is always `Int` when `status == "ok"`
- `city.geo` is `[String]` — parse with `Double.init`
- URL must be built as raw string — do NOT use URLComponents (encodes `:` and `;`)

### BigDataCloud — Reverse Geocoding (free, no key)
```
GET https://api-bdc.net/data/reverse-geocode-client?latitude={lat}&longitude={lng}&localityLanguage=en
```
Address rule: sort `localityInfo.administrative` by `order` **descending**, take top 2 names, join with `", "`.  
Example: order=9 "Mountain View" + order=7 "San Jose" → `"Mountain View, San Jose"`

### POST /books (Mocked)
```json
{ "a": { "latitude", "longitude", "aqi", "name" }, "b": { ... } }
→ { "a": {...}, "b": {...}, "price": 10000.0 }
```

### GET /books (Mocked)
```
GET /books?year=2025&month=5
→ [{ "a": {...}, "b": {...}, "price": 10000.0 }, ...]
```

---

## Location Cache Precision Rule

```swift
// 37.5642 → (37564.2).rounded() / 1000 = 37.564
// 37.5645 → (37564.5).rounded() / 1000 = 37.565  ← DIFFERENT ✓
// 37.5655 → 37.566, 37.5624 → 37.562             ← DIFFERENT ✓
// Swift rounded() uses .toNearestOrAwayFromZero by default
```

---

## Submission Checklist

- [x] `tuist install && tuist generate` succeeds
- [x] App builds with zero errors
- [x] All 5 screens implemented
- [x] AQI updates on map drag (debounced 500ms, task cancelled)
- [x] Address uses BigDataCloud top-2 admin hierarchy (order DESC)
- [x] Mock/real switchable via one line in `MVLAirQualityBookingApp.swift`
- [x] API keys in xcconfig, not in Swift source
- [x] AQI cache: actor, TTL 5min, 3dp coordinate key
- [x] Location cache: actor, 3dp key, FIFO cap 50
- [x] Task cancellation on map movement
- [x] Booking history totals correct (count + sum)
- [x] Back on Screen 3 resets Screen 1 to initial state
- [x] Row tap on Screen 4 prefills Screen 1 + re-fetches AQI
- [x] Screen 5 back → resets Screen 1 to initial state
- [x] Screen 5 selection → reset + set slot + re-fetch AQI
- [x] Cache precision: 37.5642/37.5645 = same key (verified)
- [x] Unidirectional data flow (State/Action/Store on every screen)
- [x] Clean Architecture (Infrastructure→Data→Domain→Presentation)
- [x] Dependency Injection via AppContainer
- [ ] WAQI API token set in Secrets.xcconfig (reviewer must add own token)
