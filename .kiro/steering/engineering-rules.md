# iOS Architecture & Engineering Rules

## Overview

This project follows **Clean Architecture + MVVM + Coordinator + Unidirectional Store** pattern.

| Area | Target Level |
|---|---|
| Architecture | Senior |
| SwiftUI | Senior |
| System Design | Senior |
| Concurrency | Senior |
| Debugging | Senior |
| Production Readiness | Senior |

---

## 1. Layering (Strict Clean Architecture)

The app must always follow this layer order:

1. **Infrastructure Layer** — API clients, network layer, external services (WAQI, geocoding, booking APIs)
2. **Data Layer** — DTOs / API models, repository implementations, data mapping logic
3. **Domain Layer** — Business logic, entities, repository protocols (NO implementation)
4. **Presentation Layer** — SwiftUI views, ViewModels / Stores, State / Action / Reducer logic

🚨 **Rule: Domain must NEVER depend on Data or Infrastructure.**

---

## 2. Dependency Injection System

All dependencies must be injected via protocols through a single `AppContainer`.

Required pattern for every external dependency:
- `ServiceProtocol`
- `RealService: ServiceProtocol`
- `MockService: ServiceProtocol`
- `AppContainer` decides which implementation to use

Mock ↔ real swap must be possible with **one line change**.

🚨 **Rule: Every external dependency MUST be mockable.** This includes API services, geocoding, caching, and location/AQI services.

---

## 3. Navigation Architecture

Navigation is handled **only** by `AppCoordinator`. Views must NOT contain navigation logic.

- Use `AppRoute` enum for type-safe routing
- Navigation state lives in coordinator only
- Views only trigger actions

---

## 4. State Management (Unidirectional Store)

Each feature uses:
- `State`
- `Action`
- `Store` (reducer logic)

Flow: **View → Dispatch Action → Store → State Update → View Re-render**

🚨 **Rules:**
- Views must NEVER mutate state directly
- State must be the single source of truth

---

## 5. API Design Rules

All APIs must support mock mode and real mode, switchable via `AppContainer`.

Services must be separated:
- `AQIService` — protocol + real + mock
- `GeocodingService` — protocol + real + mock
- `BookingService` — protocol + real + mock

API trigger rules:
- Debounce heavy APIs (map movement, search, scroll)
- Avoid repeated calls on UI updates

---

## 6. Security Rules

🚨 **NEVER:**
- Hardcode API keys in Swift files
- Commit secrets directly to the repo

✅ **ALWAYS:**
- Use `Config.xcconfig` or environment injection
- Load via `Info.plist` or CI/CD injected values
- Production secrets must be gitignored

---

## 7. Caching System Rules

Cache MUST include:

1. **TTL (Time to Live)** — e.g. 5–10 minute expiry
2. **Eviction Policy** — remove stale data automatically
3. **Thread Safety** — use `actor` or `NSCache`

🚨 **Rule: Never use a plain dictionary cache without protection.**

Every cached entity MUST have a unique ID (UUID / bookingID). Never use only coordinates or partial keys as cache identity.

---

## 8. Swift Concurrency Rules

Must use:
- `async/await` properly
- Structured concurrency
- Task cancellation handling

Required patterns:
- Cancel previous tasks on new trigger (map movement, search)
- Use `actor` for shared mutable state (cache, repositories)

🚨 **Rule: No uncontrolled concurrent writes to shared state.**

---

## 9. Data Integrity Rules

- Every business entity must have a unique identifier
- No implicit merging logic (e.g. same coordinates ≠ same booking)

🚨 **Rule: If identity is ambiguous → introduce an ID immediately.**

---

## 10. Memory & Lifecycle Rules

- Avoid retain cycles in closures
- Use `[weak self]` in async blocks
- Avoid unnecessary ViewModel recreation

---

## 11. Address / API Formatting Rules

- Reverse geocoding output must follow administrative hierarchy format (structured address order)
- No raw or unformatted string output

---

## 12. Production Readiness Checklist

Before marking any feature complete:

- ✔ All services mockable
- ✔ No hardcoded secrets
- ✔ Cache has TTL + thread safety
- ✔ All entities have unique ID
- ✔ Proper cancellation handling
- ✔ Coordinator handles navigation
- ✔ Store manages state only
- ✔ No direct View mutations

---

## 13. Development Mindset

Always design for:
- Failure scenarios
- Offline / slow network
- Race conditions
- Data duplication
- API inconsistency

---

## 14. How Kiro Should Use These Rules

- Validate every new feature design against these rules before implementation
- Highlight any violations before writing code
- Suggest refactors if the proposed architecture breaks any rule
- Flag security issues (hardcoded keys, missing TTL, missing IDs) immediately
