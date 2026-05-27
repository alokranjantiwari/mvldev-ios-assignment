# MVL Air Quality Booking — All Screens Audit

> Last updated: All 5 screens verified against spec. Build: ✅ Zero errors.

---

## Screen 1 — Map

### Spec Requirements

| # | Requirement | Status | Implementation |
|---|---|---|---|
| 1 | Map full-screen | ✅ | `MapRepresentable` + `.ignoresSafeArea()` |
| 2 | Marker fixed at center | ✅ | `Image("mappin.circle.fill")` in `ZStack`, `offset(y:-20)` so pin tip = screen center |
| 3 | Location permission on first launch | ✅ | `requestWhenInUseAuthorization()` → delegate → `requestLocation()` after grant |
| 4 | Initial position = user location | ✅ | `userLocationReceived` moves map once on first GPS fix. Guard prevents repeat. |
| 5 | AQI badge top-right | ✅ | `AQIBadgeView` with `padding(.top, 60)` to clear status bar |
| 6 | AQI updates on drag | ✅ | 500ms debounce, previous task cancelled on each new drag |
| 7 | A and B labels at bottom | ✅ | `locationLabel(slot: .a)` + `locationLabel(slot: .b)` |
| 8 | V Button = "Set A" initially | ✅ | `buttonTitle` derived: `locationA == nil → "Set A"` |
| 9 | Set A: fetch + store AQI + address | ✅ | `fetchAndSetLocation` — AQI + geocode fetched concurrently via `async let` |
| 10 | A Label shows address | ✅ | `pin.displayName` — nickname if set, else address |
| 11 | V Button → "Set B" after Set A | ✅ | `locationA != nil && locationB == nil → "Set B"` |
| 12 | Set B: same fetch + store | ✅ | Same code path, `slot = .b` |
| 13 | B Label shows address | ✅ | Same `displayName` logic |
| 14 | V Button → "Book" after Set B | ✅ | `locationA != nil && locationB != nil → "Book"` |
| 15 | Label tap (filled) → Screen 2 | ✅ | `coordinator.push(.locationDetail(pinID:slot:))` |
| 16 | Label tap (empty) → disabled | ✅ | `.disabled(pin == nil && !hasCachedLocations)` |

### Files
| File | Role |
|---|---|
| `Presentation/Screens/Map/MapView.swift` | UI, MapKit representable, LocationManager |
| `Presentation/Screens/Map/MapStore.swift` | State / Action / Reducer |
| `Domain/Entities/LocationPin.swift` | coordinate + AQI + address + nickname |
| `Domain/Entities/Coordinate.swift` | `clCoordinate` helper, 3dp cache key |
| `Data/Repositories/AQIRepository.swift` | actor, cache-first, TTL 5min |
| `Data/Repositories/GeocodingRepository.swift` | BigDataCloud → GeocodedAddress |

### State Machine
```
Initial:  A=nil, B=nil  → "Set A"
Set A:    A=pin, B=nil  → "Set B"
Set B:    A=pin, B=pin  → "Book"
Book tap: → Screen 3
```

### Cache Precision (verified)
```
37.5642 → 37.564 | 37.5645 → 37.564  → SAME  ✅ (spec: same)
37.5655 → 37.566 | 37.5624 → 37.562  → DIFF  ✅ (spec: different)
127.0016 → 127.002 | 127.0018 → 127.002 → SAME ✅
127.2321 → 127.232 | 127.2328 → 127.233 → DIFF ✅
```

---

## Screen 2 — Location Detail (Nickname)

### Spec Requirements

| # | Requirement | Status | Implementation |
|---|---|---|---|
| 1 | Shows selected A or B location info | ✅ | Header: slot letter + address. Row: AQI value |
| 2 | Nickname optional | ✅ | TextField pre-filled with existing nickname, empty = skip |
| 3 | Nickname max 20 chars | ✅ | `text.prefix(20)` caps input. Error shown if user pastes >20 |
| 4 | After confirm/skip → back to Screen 1 | ✅ | `coordinator.pop()` after `confirmTapped` |
| 5 | Screen 1 label shows nickname | ✅ | `locationUpdated` dispatched via `onConfirm` → `displayName` uses nickname |
| 6 | V button confirms (nickname optional) | ✅ | V button always enabled — nickname field is optional |

### Files
| File | Role |
|---|---|
| `Presentation/Screens/LocationDetail/LocationDetailView.swift` | UI |
| `Presentation/Screens/LocationDetail/LocationDetailStore.swift` | State / Action / Reducer |

### Data Flow
```
User taps filled label on Screen 1
  → coordinator.push(.locationDetail(pinID, slot))
  → LocationDetailView appears with pin data

User types nickname (optional) → .nicknameChanged → state.nickname updated
User taps V
  → .confirmTapped → pin updated with nickname
  → onConfirm callback → MapStore.dispatch(.locationUpdated(pin, slot))
  → coordinator.pop() → Screen 1 label shows nickname
```

---

## Screen 3 — Booking Confirmation

### Spec Requirements

| # | Requirement | Status | Implementation |
|---|---|---|---|
| 1 | POST /books on Book tap | ✅ | `appeared` → `createBooking()` — called once, idempotent |
| 2 | Request body: `{a:{lat,lng,aqi,name}, b:{...}}` | ✅ | `PostBooksRequest` matches spec exactly |
| 3 | Mock used (no real server) | ✅ | `MockBookingService` echoes A+B + `price: 10000` |
| 4 | Response includes optional `id` | ✅ | `PostBooksResponse.id: String?` — mock generates `"BK-XXXXXXXX"` |
| 5 | Shows A, B, price from response | ✅ | `confirmedContent` renders both locations + formatted price |
| 6 | `name` uses nickname if set | ✅ | `BookingRepository` uses `pinA.displayName` |
| 7 | V button → Screen 4 | ✅ | `coordinator.push(.bookingHistory)` |
| 8 | Back → reset Screen 1 to initial state | ✅ | Custom back button → `coordinator.resetToMap()` → `mapStore.dispatch(.reset)` |
| 9 | Retry on failure | ✅ | `.retry` action resets error + calls `createBooking()` again |

### Files
| File | Role |
|---|---|
| `Presentation/Screens/BookingConfirm/BookingConfirmView.swift` | UI |
| `Presentation/Screens/BookingConfirm/BookingConfirmStore.swift` | State / Action / Reducer |
| `Infrastructure/Services/Booking/BookingServiceProtocol.swift` | DTOs: `PostBooksRequest`, `PostBooksResponse` |
| `Infrastructure/Services/Booking/MockBookingService.swift` | Mock: echoes request + price=10000 |
| `Data/Repositories/BookingRepository.swift` | Maps pins → request, response → domain |

### Request / Response Shape
```json
POST /books
Request:  { "a": { "latitude": 36.564, "longitude": 127.001, "aqi": 30, "name": "..." },
            "b": { ... } }
Response: { "id": "BK-A1B2C3D4",
            "a": { ... }, "b": { ... }, "price": 10000 }
```

---

## Screen 4 — Booking History

### Spec Requirements

| # | Requirement | Status | Implementation |
|---|---|---|---|
| 1 | GET /books?year=X&month=Y | ✅ | Current year/month from `Calendar.current` |
| 2 | Mock response — list of BookRecordDTO | ✅ | `MockBookingData.records` — 3 items (2 from spec + 1 extra) |
| 3 | Mock JSON matches spec shape | ✅ | `BookRecordDTO` has `a`, `b`, `price` — exact spec shape |
| 4 | Total count at top | ✅ | `totalCount = bookings.count` — computed, always in sync |
| 5 | Total price sum at top | ✅ | `totalPrice = bookings.reduce(0) { $0 + $1.price }` |
| 6 | Calculated from ALL items | ✅ | No filtering — all records included |
| 7 | No pagination | ✅ | Single fetch, no page params |
| 8 | List shows location info per record | ✅ | Each row shows A name + AQI, B name + AQI |
| 9 | Always reloads on appear | ✅ | `loadTask?.cancel()` + fresh fetch every `.appeared` |
| 10 | Row tap → Screen 1 prefilled | ✅ | `prefillFromHistory` sets both A+B, `popToRoot()` |
| 11 | V Button = "Book" after row tap | ✅ | Both A+B set → `buttonState = .book` |
| 12 | AQI re-fetched after row tap | ✅ | `scheduleAQIFetch` called in `prefillFromHistory` |

### Files
| File | Role |
|---|---|
| `Presentation/Screens/BookingHistory/BookingHistoryView.swift` | UI — header + list |
| `Presentation/Screens/BookingHistory/BookingHistoryStore.swift` | State / Action / Reducer |

### Mock Data (matches spec JSON)
```json
GET /books?year=2025&month=5
[
  { "a": {"latitude":36.564,"longitude":127.001,"aqi":30,"name":"서울 A 위치"},
    "b": {"latitude":36.567,"longitude":127.000,"aqi":40,"name":"서울 B 위치"},
    "price": 10000 },
  { "a": {"latitude":36.577,"longitude":127.033,"aqi":50,"name":"서울 C 위치"},
    "b": {"latitude":36.567,"longitude":127.000,"aqi":60,"name":"서울 D 위치"},
    "price": 20000 },
  { "a": {"latitude":37.564,"longitude":126.978,"aqi":75,"name":"서울 E 위치"},
    "b": {"latitude":37.551,"longitude":126.988,"aqi":88,"name":"서울 F 위치"},
    "price": 15000 }
]
Total count: 3 | Total price: 45,000
```

---

## Screen 5 — Cached Locations Picker (Additional Feature)

### Spec Requirements

| # | Requirement | Status | Implementation |
|---|---|---|---|
| 1 | Triggered when empty label tapped | ✅ | `pin == nil` → `coordinator.push(.cachedLocations(slot:))` |
| 2 | List of cached locations | ✅ | `LocationCache.allPins()` loaded on `.appeared` |
| 3 | Alphabetical labels (A, B, C...) | ✅ | `rowLabels` array indexed by position |
| 4 | Tap to select | ✅ | `.locationSelected(pin)` dispatched |
| 5 | After selection: update button state | ✅ | `reset` → `locationUpdated(pin, slot)` → button derives from state |
| 6 | A not set → Set A after selection | ✅ | `slot = .a` → `locationA = pin` → `buttonTitle = "Set B"` |
| 7 | B not set → Set B after selection | ✅ | `slot = .b` → `locationB = pin` → `buttonTitle = "Book"` |
| 8 | **Back → reset Screen 1 to initial state** | ✅ | Custom back button → `coordinator.resetToMap()` |
| 9 | **Selection → reset then apply** | ✅ | `mapStore.dispatch(.reset)` → `locationUpdated` → `mapMoved` (re-fetch AQI) → `popToRoot()` |

### Files
| File | Role |
|---|---|
| `Presentation/Screens/CachedLocations/CachedLocationsView.swift` | UI — list + back button |
| `Presentation/Screens/CachedLocations/CachedLocationsStore.swift` | State / Action / Reducer |
| `Infrastructure/Cache/LocationCache.swift` | actor, 3dp key, FIFO cap 50 |

### Selection Flow
```
User taps empty A label on Screen 1
  → coordinator.push(.cachedLocations(slot: .a))
  → Screen 5 loads cached pins

User taps a pin
  → .locationSelected(pin)
  → onSelected callback:
      1. mapStore.dispatch(.reset)           ← reset to initial state
      2. mapStore.dispatch(.locationUpdated(pin, .a))  ← set slot A
      3. mapStore.dispatch(.mapMoved(pin.coordinate))  ← re-fetch AQI
      4. coordinator.popToRoot()             ← back to Screen 1

User taps Back (no selection)
  → coordinator.resetToMap()                ← reset to initial state
  → popToRoot()
```

---

## Additional Features Audit

| Feature | Status | Notes |
|---|---|---|
| Unidirectional data flow | ✅ | State / Action / Store pattern on every screen |
| Clean Architecture | ✅ | Infrastructure → Data → Domain → Presentation, no layer violations |
| Dependency Injection | ✅ | `AppContainer` — one-line mock↔real swap |
| Cache by coordinates (3dp) | ✅ | `LocationCache` actor, key = `"\(lat3dp),\(lng3dp)"` |
| Cache precision: 37.5642/37.5645 = same | ✅ | Both → `37.564` — verified with math |
| Cache precision: 37.5655/37.5624 = diff | ✅ | `37.566` vs `37.562` — verified with math |
| Screen 5: empty label → cached list | ✅ | `hasCachedLocations` flag enables tap |
| Screen 5: select → update button state | ✅ | Reset + set slot → button derives from state |
| Screen 5: back → reset Screen 1 | ✅ | Custom back button → `resetToMap()` |
| Screen 4 row tap → Screen 1 prefilled | ✅ | `prefillFromHistory` sets A+B |
| Screen 4 row tap → V Button = "Book" | ✅ | Both slots set → `buttonState = .book` |
| Screen 4 row tap → AQI re-fetched | ✅ | `scheduleAQIFetch` called in `prefillFromHistory` |

---

## Architecture Compliance

| Rule | Status |
|---|---|
| Domain never imports Infrastructure | ✅ |
| All services mockable (protocol + real + mock) | ✅ AQI, Geocoding, Booking |
| AppContainer = single DI root | ✅ |
| Navigation only in Coordinator | ✅ Views call `coordinator.push/pop/reset` only |
| State mutation only in Store | ✅ Views dispatch actions, never mutate state |
| API keys never hardcoded | ✅ xcconfig → Info.plist → AppConfig |
| AQI cache: actor + TTL + eviction | ✅ 5min TTL, evict on access |
| Location cache: actor + 3dp key + FIFO cap | ✅ cap=50 |
| Task cancellation on map drag | ✅ debounceTask?.cancel() |
| `[weak self]` in async closures | ✅ all Task blocks |
| Alamofire for real networking | ✅ AlamofireHTTPClient in .real mode |

---

## Known Limitations (Per Spec)

- Location denial not handled — spec: "You do not need to handle the case where the user denies"
- No backend for booking — `MockBookingService` used for POST/GET /books
- AQI errors are silent — badge shows `--`, no alert (background fetch)
- Location cache is session-only — cleared on app restart
