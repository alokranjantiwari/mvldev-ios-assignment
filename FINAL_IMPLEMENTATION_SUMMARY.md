# MVL Air Quality Booking — Final Implementation Summary

> **Assignment:** MVL iOS Developer Take-Home  
> **Spec:** [Notion assignment](https://www.notion.so/mvlchain/MVL-iOS-Developer-Assignment-286d814b821b80c081f5f9d4af5791b6)  
> **Status:** All 5 screens implemented end-to-end. Suitable for interview review.

This document replaces `IMPLEMENTATION_PLAN.md` and `SCREENS_AUDIT.md` as the single source of truth.

---

## 1. Executive Summary

A SwiftUI iOS app that lets users pick two map locations (A and B), view air quality and addresses, book via a mocked API, and browse history. Architecture is **practical Clean Architecture** with **unidirectional State/Action/Store** per screen (not TCA). Networking uses **Alamofire** for live AQI and geocoding; **booking is mocked** per assignment (no backend).

**Deliberately avoided:** TCA, third-party DI, Google Maps SDK, enterprise folder sprawl, excessive protocols/generics, real booking backend, disk persistence, unit-test boilerplate.

---

## 2. Tech Stack & Dependencies

| Item | Choice | Notes |
|------|--------|--------|
| Language | Swift 6 | |
| UI | SwiftUI (programmatic only) | No storyboards/xibs |
| Project | Tuist | `tuist install` + `tuist generate` |
| Maps | **MapKit** (`MKMapView`) | Assignment allows MapKit with SwiftUI instead of Google Maps |
| HTTP | **Alamofire 5.10.2** | Via `AlamofireHTTPClient` |
| State | `ObservableObject` + `@Published` Stores | Not TCA |
| DI | `AppContainer` constructor injection | No Swinject/Factory |
| AQI API | WAQI geo feed | Token via xcconfig → `AppConfig` |
| Geocoding | BigDataCloud reverse-geocode (free) | Top-2 `administrative` names by `order` DESC |

---

## 3. Architecture

### 3.1 Layering (Clean Architecture — practical)

```
MVLAirQualityBooking/Sources/
├── MVLAirQualityBookingApp.swift     Entry, AppContainer wiring
├── DI/AppContainer.swift             Mock/real switch, store factories
├── Domain/                           Entities + repository protocols (no UI/HTTP)
├── Data/                             Repositories, mappers
├── Infrastructure/                   HTTP, caches, service implementations, DTOs
└── Presentation/
    ├── Coordinator/                  AppCoordinator, AppRoute, RootView
    ├── DesignSystem.swift            Colors, spacing constants
    ├── DesignComponents.swift        Shared buttons, rows, chevron back
    └── Screens/{Map,LocationDetail,BookingConfirm,BookingHistory,CachedLocations}/
```

**Dependency rule:** Domain never imports Infrastructure or Presentation. Presentation depends on Domain protocols via repositories injected from `AppContainer`.

### 3.2 State management (unidirectional, Store pattern)

Each screen has:

- `*State` — equatable snapshot
- `*Action` — events from UI
- `*Store` — `dispatch(_:)` mutates state, runs async work

Views call `store.dispatch(...)` only; they do not mutate business state directly.

**Not TCA:** Same *ideas* (single reducer path, predictable updates) without the ComposableArchitecture dependency.

### 3.3 Navigation

- `NavigationStack` + typed `AppRoute` enum
- `AppCoordinator` owns `NavigationPath` and long-lived `MapStore` / `BookingHistoryStore`
- Views: `coordinator.push`, `pop`, `popToRoot`, `resetToMap`
- Shared back: `.navigationChevronBack { }` (chevron only, consistent across screens 2–5)

```mermaid
flowchart TD
    Map[Screen1_Map] -->|filled A/B label| Detail[Screen2_LocationDetail]
    Map -->|empty A/B label| Cache[Screen5_CachedLocations]
    Map -->|Book| Confirm[Screen3_BookingConfirm]
    Confirm -->|V| History[Screen4_BookingHistory]
    History -->|row tap| Map
    Detail -->|V / back| Map
    Cache -->|select / back| Map
    Confirm -->|chevron back| Map
```

### 3.4 Tradeoffs (assignment-friendly)

| Decision | Why |
|----------|-----|
| MapKit vs Google Maps | Fewer setup steps; spec permits MapKit with SwiftUI |
| Store vs TCA | Meets unidirectional requirement without migration cost |
| Mock booking only in `.real` | No server; repositories stay real-shaped |
| Session `LocationCache` | Meets coordinate cache requirement; no Core Data |
| Stores on coordinator | Prevents recreation on navigation; simple ownership |
| Single `AppContainer` | One-line mock/real toggle for reviewers |

---

## 4. Implemented Features (by screen)

### Screen 1 — Map (`MapView`, `MapStore`)

| Requirement | Done |
|-------------|------|
| Full-screen map, center pin (`icon-pin`) | Yes |
| AQI top-right, updates on map drag | Yes — 500ms debounce, task cancel |
| Initial location = user GPS (once) | Yes |
| Location permission on launch | Yes (denial not handled — per spec) |
| A/B labels + V button: Set A → Set B → Book | Yes |
| Set A/B: concurrent AQI + reverse geocode | Yes |
| Label tap (filled) → Screen 2 | Yes |
| Label tap (empty) → Screen 5 | Yes |
| Bottom panel flush to screen bottom | Yes — `safeAreaInset(edge: .bottom)` |

### Screen 2 — Location detail (`LocationDetailView`, `LocationDetailStore`)

| Requirement | Done |
|-------------|------|
| Show location + AQI | Yes |
| Optional nickname, max 20 chars | Yes |
| Return to map; label shows nickname | Yes — `displayName` |
| Nickname 32pt above V button | Yes — `fieldToButtonSpacing` |

### Screen 3 — Booking confirm (`BookingConfirmView`, `BookingConfirmStore`)

| Requirement | Done |
|-------------|------|
| POST `/books` on appear (mock) | Yes |
| Body: `{ a, b }` with lat/lng/aqi/name | Yes |
| Show A, B, price; nickname rows when set | Yes |
| V → Screen 4 | Yes |
| Back → reset map to initial | Yes — `popToRoot` + `MapStore.reset` |
| Price row above V button | Yes |

### Screen 4 — History (`BookingHistoryView`, `BookingHistoryStore`)

| Requirement | Done |
|-------------|------|
| GET `/books?year=&month=` (mock) | Yes — current calendar month |
| Total count + total price (all items) | Yes |
| List: A name, B name, price | Yes |
| Row tap → prefill A+B, V = Book, re-fetch AQI | Yes |

### Screen 5 — Cached locations (`CachedLocationsView`, `CachedLocationsStore`)

| Requirement | Done |
|-------------|------|
| List session-cached pins (A, B, C…) | Yes |
| Select → reset map, apply slot, re-fetch AQI | Yes |
| Back → reset map | Yes — `resetToMap()` |

---

## 5. Networking & Mocking

### 5.1 Structure

```
HTTPClientProtocol
  └── AlamofireHTTPClient (GET + JSON decode)

AQIServiceProtocol → RealAQIService | MockAQIService
GeocodingServiceProtocol → RealGeocodingService | MockGeocodingService
BookingServiceProtocol → MockBookingService | RealBookingService (stub)

*Repository → maps DTOs ↔ domain, applies caches where needed
```

### 5.2 Mock strategy

- **Boundary:** Mock/real swap only in `AppContainer.init(mode:)` — repositories and stores unchanged.
- **`.real` (default):** Live WAQI + BigDataCloud; **booking stays `MockBookingService`**.
- **`.mock`:** All three services mocked — full offline demo.

```swift
// MVLAirQualityBookingApp.swift
let container = AppContainer(mode: .real)  // or .mock
```

### 5.3 API contracts

**WAQI** — `GET .../feed/geo:{lat};{lng}/?token=` (raw URL string; do not use `URLComponents` on path)

**BigDataCloud** — `GET .../reverse-geocode-client?latitude=&longitude=`  
Address = top 2 `localityInfo.administrative` names sorted by `order` descending, joined with `", "`.

**POST /books** (mock)

```json
{ "a": { "latitude", "longitude", "aqi", "name" }, "b": { ... } }
→ { "a", "b", "price": 10000, "id": "BK-..." }
```

**GET /books?year=2025&month=5** (mock) — array of same shape + `price`; 3 sample records in `MockBookingService`.

---

## 6. Caching

### 6.1 AQI cache (`AQICache` actor)

- Key: coordinates rounded to **3 decimal places**
- TTL: **5 minutes**, eviction on access
- Used by `AQIRepository` before network

### 6.2 Location cache (`LocationCache` actor)

- Key: `"lat3dp,lng3dp"` (same rounding as AQI)
- **Same key examples:** 37.5642 & 37.5645 → `37.564`; **different:** 37.5655 vs 37.5624
- FIFO cap: **50** entries, session-only (cleared on app restart)
- Populates on Set A/B; powers Screen 5 picker; nickname updates via `updateNickname`

### 6.3 Map AQI debouncing

- `scheduleAQIFetch`: cancel prior task, sleep 500ms, fetch
- Avoids hammering WAQI while dragging

---

## 7. Shared UI (`DesignSystem`, `DesignComponents`)

- **Tokens:** `#FFC400` V button, label backgrounds, spacing (map bottom 168pt panel, 32pt field-to-button, etc.)
- **Components:** `PrimaryVButton`, `AQIDetailRow`, `LocationSectionHeader`, `DetailLabelRow`, `NavigationChevronBackButton`
- **Map:** `MapRepresentable` (UIKit bridge) — required for center-fixed pin + drag callbacks

---

## 8. Performance & Code Quality Notes

| Area | Approach |
|------|----------|
| Re-renders | State isolated per screen; map debounce limits AQI calls |
| Retain cycles | `[weak self]` / `[weak coordinator]` in async callbacks |
| Main thread | Stores `@MainActor`; network async/await |
| Duplicate API calls | Debounce + idempotent `appeared` on booking confirm |
| Testability | Protocol-based services + `AppContainer(mode: .mock)` |
| Tests | Placeholder unit test target only (not required for assignment) |

**No large refactor** to Features/Shared/Core folders — current layer names are sufficient for scope.

---

## 9. How to Run

```bash
cd MVLAirQualityBooking
tuist install
tuist generate
open MVLAirQualityBooking.xcworkspace
```

1. Copy `Configurations/Secrets.xcconfig.template` → `Secrets.xcconfig`
2. Set `WAQI_API_TOKEN` (or use `demo` in Debug.xcconfig)
3. Build & run on simulator

**Offline:** Set `AppContainer(mode: .mock)` in `MVLAirQualityBookingApp.swift`.

**After adding new Swift files:** Run `tuist generate` so Xcode includes them in the target.

---

## 10. Pending / Optional Improvements

| Item | Priority | Notes |
|------|----------|--------|
| WAQI token for reviewer | Required for live AQI | `Secrets.xcconfig` |
| `RealBookingService` + HTTP POST | Low | When backend exists |
| Google Maps SDK | Optional | MapKit satisfies spec |
| Persistent location cache | Optional | Spec only requires session cache |
| Location permission denied UX | Out of scope | Per assignment |
| Unit tests for stores/repositories | Nice-to-have | |
| SwiftLint / foreground cache eviction | Polish | |
| Bundled Pretendard font | Polish | Falls back to system bold |

---

## 11. Key Files Quick Reference

| Concern | File |
|---------|------|
| Entry + DI mode | `MVLAirQualityBookingApp.swift`, `DI/AppContainer.swift` |
| Navigation | `Presentation/Coordinator/AppCoordinator.swift`, `AppRoute.swift`, `RootView.swift` |
| Map | `Presentation/Screens/Map/MapView.swift`, `MapStore.swift` |
| Design tokens | `Presentation/DesignSystem.swift` |
| Shared UI | `Presentation/DesignComponents.swift` |
| Booking mock | `Infrastructure/Services/Booking/MockBookingService.swift` |
| Caches | `Infrastructure/Cache/AQICache.swift`, `LocationCache.swift` |
| Tuist | `Project.swift`, `Tuist/Package.swift` |

---

## 12. Submission Checklist

- [x] All 5 screens + flows
- [x] Alamofire for real HTTP
- [x] Programmatic SwiftUI UI
- [x] Mock/real switch without polluting business logic
- [x] Clean Architecture layers respected
- [x] Unidirectional Store per screen
- [x] 3dp coordinate caching
- [x] API keys outside Swift source (xcconfig)
- [x] Debounced map AQI + task cancellation
- [ ] Reviewer WAQI token in `Secrets.xcconfig` (for live AQI demo)
