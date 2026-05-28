# Project Structure

Visual map of the repository and Xcode target. For behavior, architecture, and flows see **[FINAL_IMPLEMENTATION_SUMMARY.md](FINAL_IMPLEMENTATION_SUMMARY.md)**.

---

## Repository root

```
mvldev-assignment-...-iOS-Alok-Tiwari/
├── FINAL_IMPLEMENTATION_SUMMARY.md   ← architecture, features, mocking, run guide
├── PROJECT_STRUCTURE.md              ← this file
│
└── MVLAirQualityBooking/             ← Tuist project root
    ├── Project.swift
    ├── Tuist.swift
    ├── Tuist/
    │   └── Package.swift             ← Alamofire dependency
    ├── Configurations/
    │   ├── Debug.xcconfig
    │   ├── Release.xcconfig
    │   └── Secrets.xcconfig.template
    │
    └── MVLAirQualityBooking/         ← app target sources
        ├── Sources/
        ├── Resources/
        └── Tests/
```

---

## App target — `Sources/` (Clean Architecture)

```
Sources/
│
├── MVLAirQualityBookingApp.swift          @main — AppContainer + coordinator bootstrap
│
├── DI/
│   └── AppContainer.swift                 mock/real wiring, store factories
│
├── Domain/                                pure models & contracts (no UI / HTTP)
│   ├── Entities/
│   │   ├── Coordinate.swift               lat/lng + 3dp cache key
│   │   ├── LocationPin.swift              A/B pin, nickname, displayName
│   │   ├── GeocodedAddress.swift
│   │   └── BookingRecord.swift
│   └── Repositories/
│       ├── AQIRepositoryProtocol.swift
│       ├── GeocodingRepositoryProtocol.swift
│       └── BookingRepositoryProtocol.swift
│
├── Data/                                  repositories + DTO mapping
│   ├── Mappers/
│   │   ├── AQIMapper.swift
│   │   ├── GeocodingMapper.swift
│   │   └── BookingMapper.swift
│   └── Repositories/
│       ├── AQIRepository.swift            uses AQICache
│       ├── GeocodingRepository.swift
│       └── BookingRepository.swift
│
├── Infrastructure/                        network, cache, API services
│   ├── Config/
│   │   └── AppConfig.swift                WAQI token from Info.plist
│   ├── Network/
│   │   ├── HTTPClient.swift               protocol
│   │   └── AlamofireHTTPClient.swift
│   ├── Cache/
│   │   ├── AQICache.swift                 actor, 5min TTL, 3dp key
│   │   └── LocationCache.swift            actor, FIFO 50, 3dp key
│   └── Services/
│       ├── AQI/
│       │   ├── AQIServiceProtocol.swift
│       │   ├── RealAQIService.swift       WAQI
│       │   ├── MockAQIService.swift
│       │   └── WAQIResponseDTO.swift
│       ├── Geocoding/
│       │   ├── GeocodingServiceProtocol.swift
│       │   ├── RealGeocodingService.swift BigDataCloud
│       │   ├── MockGeocodingService.swift
│       │   └── BigDataCloudResponseDTO.swift
│       └── Booking/
│           ├── BookingServiceProtocol.swift   POST/GET DTOs
│           ├── MockBookingService.swift       used in production mode
│           └── RealBookingService.swift       stub
│
└── Presentation/                          SwiftUI + navigation
    ├── DesignSystem.swift                 colors, spacing constants
    ├── DesignComponents.swift             V button, AQI row, chevron back
    │
    ├── Coordinator/
    │   ├── AppCoordinator.swift           NavigationPath, map store owner
    │   ├── AppRoute.swift                 typed routes
    │   └── RootView.swift                 NavigationStack destinations
    │
    └── Screens/
        ├── Map/                           Screen 1
        │   ├── MapView.swift              MapKit + bottom panel
        │   └── MapStore.swift
        ├── LocationDetail/                Screen 2 — nickname
        │   ├── LocationDetailView.swift
        │   └── LocationDetailStore.swift
        ├── BookingConfirm/                Screen 3 — POST /books
        │   ├── BookingConfirmView.swift
        │   └── BookingConfirmStore.swift
        ├── BookingHistory/                Screen 4 — GET /books
        │   ├── BookingHistoryView.swift
        │   └── BookingHistoryStore.swift
        └── CachedLocations/               Screen 5 — cache picker
            ├── CachedLocationsView.swift
            └── CachedLocationsStore.swift
```

---

## Resources & tests

```
Resources/
├── Assets.xcassets/
│   ├── AppIcon.appiconset/
│   ├── AccentColor.colorset/
│   └── icon-pin.imageset/           center map pin
└── Preview Content/

Tests/
└── MVLAirQualityBookingTests.swift    placeholder
```

---

## Layer flow (data direction)

```mermaid
flowchart TB
    subgraph presentation [Presentation]
        View[SwiftUI View]
        Store[Store State/Action]
        Coord[AppCoordinator]
    end

    subgraph data [Data]
        Repo[Repository]
        Mapper[Mapper]
    end

    subgraph domain [Domain]
        Entity[Entities]
        Proto[Repository Protocol]
    end

    subgraph infra [Infrastructure]
        Service[AQI / Geocoding / Booking Service]
        HTTP[AlamofireHTTPClient]
        Cache[AQICache / LocationCache]
    end

    View --> Store
    Store --> Repo
    Repo --> Proto
    Repo --> Service
    Repo --> Cache
    Service --> HTTP
    Mapper --> Entity
```

---

## Screen → files

| Screen | View | Store |
|--------|------|-------|
| 1 Map | `Screens/Map/MapView.swift` | `MapStore.swift` |
| 2 Detail | `Screens/LocationDetail/LocationDetailView.swift` | `LocationDetailStore.swift` |
| 3 Confirm | `Screens/BookingConfirm/BookingConfirmView.swift` | `BookingConfirmStore.swift` |
| 4 History | `Screens/BookingHistory/BookingHistoryView.swift` | `BookingHistoryStore.swift` |
| 5 Cached | `Screens/CachedLocations/CachedLocationsView.swift` | `CachedLocationsStore.swift` |

---

## Generate & open (Tuist)

```bash
cd MVLAirQualityBooking
tuist install && tuist generate
open MVLAirQualityBooking.xcworkspace
```

After adding new `.swift` files under `Sources/`, run `tuist generate` again.
