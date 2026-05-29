# Submission Notes — MVL Air Quality Booking

## Run

```bash
# Tuist manifest is in MVLAirQualityBooking/ (parent of Sources/), NOT in MVLAirQualityBooking/MVLAirQualityBooking/
cd MVLAirQualityBooking
tuist install && tuist generate
open MVLAirQualityBooking.xcworkspace
```

If Tuist says **Manifest not found** under `.../MVLAirQualityBooking/MVLAirQualityBooking`, run `cd ..` first — you are one folder too deep.

1. Copy `MVLAirQualityBooking/Configurations/Secrets.xcconfig.template` → `Secrets.xcconfig`
2. Set `WAQI_API_TOKEN` to a valid token (or rely on Debug fallback `demo` with limited data)
3. Build & run on simulator or device

## Modes

| Mode | How | AQI / Geocode | Booking |
|------|-----|---------------|---------|
| **`.real`** (default) | `AppContainer(mode: .real)` in `MVLAirQualityBookingApp.swift` | Live APIs (Alamofire) | **Mock** (no backend per assignment) |
| **`.mock`** | Change to `AppContainer(mode: .mock)` | Mock services | Mock (offline demo) |

Booking is intentionally mocked in production mode — only AQI and reverse geocoding hit the network.

## Reviewer checklist

- [ ] Location permission on first launch
- [ ] Drag map → debounced AQI updates
- [ ] Set A / Set B → live address + AQI
- [ ] Nickname on detail screen
- [ ] Book → confirm → history shows **your** booking at top of list
- [ ] History row → map prefilled with center on location A
- [ ] Booking confirm **Back** resets map (edge swipe disabled on that screen)
- [ ] Cached locations **Back** returns without clearing A/B

## Secrets

- API keys are **not** in Swift source; they come from xcconfig → Info.plist via `AppConfig`.
- `Secrets.xcconfig` is gitignored — do not commit real tokens.
