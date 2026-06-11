# Assignment — Problem Statement (Simple Summary)

Build a **5-screen iOS app** where a user picks two map locations and books a ride, with live air quality data shown throughout.

---

## Screen 1 — Map

> **Code files:** `Screens/Map/MapView.swift` · `Screens/Map/MapStore.swift`

- Show a full-screen map with a **pin fixed at the center**
- Top-right corner: show live **AQI value** that updates every time the user drags the map
- Bottom area: **A label**, **B label**, and a yellow **V button**
- V button changes label based on state:
  - Initially shows **"Set A"**
  - After A is set, shows **"Set B"**
  - After both are set, shows **"Book"**
- Pressing V button fetches the **address + AQI** for the current pin position and stores it
- Tapping a **filled** label (address shown) → go to **Screen 2**
- Tapping an **empty** label (no address yet) → go to **Screen 5**

---

## Screen 2 — Location Detail

> **Code files:** `Screens/LocationDetail/LocationDetailView.swift` · `Screens/LocationDetail/LocationDetailStore.swift`

- Shows the selected location's **address** and **AQI**
- User can optionally type a **nickname** (max 20 characters)
- Press V → go back to Screen 1
- The map label now shows the **nickname** instead of the address (if set)

---

## Screen 3 — Booking Confirm

> **Code files:** `Screens/BookingConfirm/BookingConfirmView.swift` · `Screens/BookingConfirm/BookingConfirmStore.swift`

- Automatically calls **POST /books** with A and B location data when screen opens
- Displays **A info**, **B info**, and **price** from the API response
- Press V → go to **Screen 4** (Booking History)
- Press Back → **reset the map** to blank state (A and B cleared)

---

## Screen 4 — Booking History

> **Code files:** `Screens/BookingHistory/BookingHistoryView.swift` · `Screens/BookingHistory/BookingHistoryStore.swift`

> Shows your **past bookings** fetched from the server.

- Calls **GET /books?year=&month=** using the current date
- Top of screen shows **Total Count** and **Total Price** of all bookings
- Below that: a scrollable list of **A/B booking pairs** — each row shows name, AQI, and price
- Tapping a row → goes back to the map with **both A and B prefilled** from that booking, V button = "Book", AQI re-fetched live

---

## Screen 5 — Cached Locations

> **Code files:** `Screens/CachedLocations/CachedLocationsView.swift` · `Screens/CachedLocations/CachedLocationsStore.swift`

> Shows **pins you personally set** on the map during this session.

- Displays a list of individual locations stored locally on the device (session only)
- Tapping a location → fills **just the one empty slot** (A or B, whichever brought you here)
- The V button on the map updates automatically based on what is now filled
- Pressing Back → returns to map with no changes

---

## Screen 4 vs Screen 5 — Key Difference

| | Screen 4 | Screen 5 |
|---|---|---|
| **Shows** | Past bookings (A+B pairs) | Individual pins you set this session |
| **Data from** | Server API | Local device memory |
| **How to reach** | V button on Screen 3 | Tap an empty label on Screen 1 |
| **Tap action** | Prefills both A and B on map | Fills just the one empty slot |

---

## Supporting Code — Key Files

| File | Role |
|------|------|
| `DI/AppContainer.swift` | Composition root — wires all services, repos, and store factories |
| `Coordinator/AppCoordinator.swift` | Owns `NavigationPath`; push / pop / reset |
| `Coordinator/AppRoute.swift` | Typed route enum for all 5 screens |
| `Coordinator/RootView.swift` | `NavigationStack` container; maps route → destination view |
| `Data/Mappers/GeocodingMapper.swift` | Builds address from top-2 `administrative` entries by highest `order`, displayed general → specific |
| `Infrastructure/Services/Booking/MockBookingService.swift` | Loads `MockBookings.json`; simulates POST + GET |
| `Infrastructure/Services/Geocoding/MockGeocodingService.swift` | Loads `MockGeocodingResponse.json`; returns Korean location data |
| `Resources/MockData/MockBookings.json` | Exact spec GET /books JSON with Korean names |
| `Resources/MockData/MockGeocodingResponse.json` | Exact spec `localityInfo` block for Seocho District, Yangjae 2(i)-dong |
| `Infrastructure/Cache/LocationCache.swift` | Session-scoped FIFO actor; 50-entry cap; keyed by 3dp coordinates |
| `Infrastructure/Cache/AQICache.swift` | 5-minute TTL actor; keyed by 3dp coordinates |
| `Presentation/DesignSystem.swift` | All colour / font / spacing tokens |
| `Presentation/DesignComponents.swift` | Shared UI components (PrimaryVButton, BookingHistoryPairRow, etc.) |

---

## Rules & Constraints

- Use **Alamofire** for all network calls
- Use **MapKit** (SwiftUI path) or Google Maps
- No real backend provided — **mock** the booking API
- Mock data must not pollute business logic (clean separation)
- All UI must be **code-based** — no storyboards or Interface Builder
- **API key** must not be hardcoded in source code
- Location permission must be **requested on first launch**
- You do not need to handle the case where the user **denies** location permission

---

## API Endpoints

| Method | Endpoint | Purpose |
|---|---|---|
| `POST` | `/books` | Create a booking with A + B data |
| `GET` | `/books?year=&month=` | Fetch booking history for a given month |

**AQI data:** WAQI Geo Feed API — `https://api.waqi.info/feed/geo:{lat};{lng}/?token={token}`

**Address data:** BigDataCloud Reverse Geocode — `https://api-bdc.net/data/reverse-geocode-client`
- Take the **two entries with the highest `order`** from `localityInfo.administrative`
- Display them in **ascending order** (general → specific): e.g. "Seocho District, Yangjae 2(i)-dong"

---

## Optional (Additional) Features

- Unidirectional data flow (Action → ViewModel → State → View)
- MVVM + Coordinator + Repository + Network Layer + AppContainer DI (no UseCase, no DI library)
- Dependency Injection via manual constructor injection (AppContainer)
- Cache searched locations by coordinates (3 decimal place precision)
- Screen 5 implementation (cached locations picker)
- Reset map state when returning from Screen 3 via Back
- Re-fetch AQI when navigating to map from Screen 4 history row tap
