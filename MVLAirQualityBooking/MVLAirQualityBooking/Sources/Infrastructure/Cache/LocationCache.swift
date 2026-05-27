import Foundation

/// Thread-safe location pin cache using Swift actor.
/// Keyed by coordinate rounded to 3 decimal places.
/// Assignment rule: 37.5642,127.0016 and 37.5645,127.0018 → same key.
/// No TTL — persists for the session. Capped at 50 entries (FIFO eviction).
actor LocationCache {
    private var store: [String: LocationPin] = [:]
    private var insertionOrder: [String] = []
    private let maxEntries = 50

    // MARK: - Read

    func pin(for coordinate: Coordinate) -> LocationPin? {
        store[key(for: coordinate)]
    }

    func allPins() -> [LocationPin] {
        // Return in insertion order (most recent last)
        insertionOrder.compactMap { store[$0] }
    }

    // MARK: - Write

    func insert(_ pin: LocationPin) {
        let k = key(for: pin.coordinate)
        if store[k] == nil {
            insertionOrder.append(k)
        }
        store[k] = pin

        // FIFO eviction when over capacity
        while store.count > maxEntries, let oldest = insertionOrder.first {
            store.removeValue(forKey: oldest)
            insertionOrder.removeFirst()
        }
    }

    func updateNickname(_ nickname: String?, for coordinate: Coordinate) {
        let k = key(for: coordinate)
        guard var pin = store[k] else { return }
        pin = LocationPin(
            id: pin.id,
            coordinate: pin.coordinate,
            aqi: pin.aqi,
            address: pin.address,
            nickname: nickname
        )
        store[k] = pin
    }

    func invalidateAll() {
        store.removeAll()
        insertionOrder.removeAll()
    }

    // MARK: - Key

    /// Round lat/lng to 3 decimal places for equality check.
    func key(for coordinate: Coordinate) -> String {
        let lat = (coordinate.latitude  * 1000).rounded() / 1000
        let lng = (coordinate.longitude * 1000).rounded() / 1000
        return "\(lat),\(lng)"
    }
}
