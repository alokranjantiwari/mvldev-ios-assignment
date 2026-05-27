import Foundation

/// Thread-safe AQI value cache using Swift actor.
/// Keyed by coordinate string rounded to 3 decimal places. TTL: 5 minutes.
/// Caches both valid AQI values and "unavailable" results to avoid redundant API calls.
actor AQICache {

    // MARK: - Cache Result

    enum CacheResult {
        case hit(Int?)   // found in cache — value may be nil (station unavailable)
        case miss        // not in cache or expired
    }

    // MARK: - Private

    private struct Entry {
        let value: Int?
        let expiresAt: Date
    }

    private var store: [String: Entry] = [:]
    private let ttl: TimeInterval

    init(ttl: TimeInterval = 300) { // 5 minutes
        self.ttl = ttl
    }

    // MARK: - Read

    func lookup(for key: String) -> CacheResult {
        guard let entry = store[key] else { return .miss }
        guard entry.expiresAt > Date() else {
            store.removeValue(forKey: key)  // evict on access
            return .miss
        }
        return .hit(entry.value)
    }

    // MARK: - Write

    func insert(aqi: Int?, for key: String) {
        store[key] = Entry(value: aqi, expiresAt: Date().addingTimeInterval(ttl))
    }

    // MARK: - Maintenance

    func evictExpired() {
        let now = Date()
        store = store.filter { $0.value.expiresAt > now }
    }

    func invalidateAll() {
        store.removeAll()
    }
}
