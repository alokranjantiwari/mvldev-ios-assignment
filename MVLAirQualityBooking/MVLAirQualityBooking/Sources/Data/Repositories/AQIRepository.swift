import Foundation

actor AQIRepository: AQIRepositoryProtocol {
    private let service: AQIServiceProtocol
    private let cache: AQICache

    init(service: AQIServiceProtocol, cache: AQICache = AQICache()) {
        self.service = service
        self.cache = cache
    }

    func fetchAQI(coordinate: Coordinate) async throws -> Int? {
        let key = cacheKey(for: coordinate)

        // Cache-first: return immediately if we have a valid entry
        switch await cache.lookup(for: key) {
        case .hit(let value):
            return value
        case .miss:
            break
        }

        // Cache miss — call the API
        let response = try await service.fetchAQI(lat: coordinate.latitude, lng: coordinate.longitude)
        let value = AQIMapper.toAQIValue(response)

        // Store result (including nil = unavailable) to prevent redundant calls
        await cache.insert(aqi: value, for: key)
        return value
    }

    // MARK: - Private
    
    private func cacheKey(for coordinate: Coordinate) -> String {
        let lat = (coordinate.latitude  * 1000).rounded() / 1000
        let lng = (coordinate.longitude * 1000).rounded() / 1000
        return "\(lat),\(lng)"
    }
}
