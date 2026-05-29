# MVLAirQualityBooking (Tuist)

## Important: run Tuist from **this** folder

`Project.swift` and `Tuist.swift` live here:

```
MVLAirQualityBooking/          ← run `tuist generate` here
├── Project.swift
├── Tuist.swift
├── Configurations/
└── MVLAirQualityBooking/      ← app sources only (NOT the Tuist root)
    ├── Sources/
    ├── Resources/
    └── Tests/
```

If you see:

```text
Manifest not found at path .../MVLAirQualityBooking/MVLAirQualityBooking
```

you are inside the **inner** `MVLAirQualityBooking` folder. Go up one level:

```bash
cd ..
tuist generate
```

## Setup

```bash
# From this directory (where Project.swift is):
cd /path/to/MVLAirQualityBooking

tuist install
tuist generate
open MVLAirQualityBooking.xcworkspace
```

Copy `Configurations/Secrets.xcconfig.template` → `Configurations/Secrets.xcconfig` and set `WAQI_API_TOKEN`.

See also [../SUBMISSION.md](../SUBMISSION.md) at the repo root.
