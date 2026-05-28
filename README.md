# MVL Air Quality Booking (iOS Assignment)

SwiftUI app for selecting two map locations, viewing air quality, booking via mocked API, and browsing history.

**Assignment spec:** [Notion link](https://www.notion.so/mvlchain/MVL-iOS-Developer-Assignment-286d814b821b80c081f5f9d4af5791b6?source=copy_link)

**Documentation:** See **[FINAL_IMPLEMENTATION_SUMMARY.md](FINAL_IMPLEMENTATION_SUMMARY.md)** for architecture, screen flows, mocking, caching, and submission checklist.

Legacy docs (`IMPLEMENTATION_PLAN.md`, `SCREENS_AUDIT.md`) redirect to the final summary.

## Quick start

```bash
cd MVLAirQualityBooking
tuist install
tuist generate
open MVLAirQualityBooking.xcworkspace
```

1. `cp Configurations/Secrets.xcconfig.template Configurations/Secrets.xcconfig`
2. Set `WAQI_API_TOKEN` for live AQI, or use `AppContainer(mode: .mock)` in `MVLAirQualityBookingApp.swift` for offline demo.
