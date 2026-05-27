import Foundation

protocol AQIRepositoryProtocol: Sendable {
    func fetchAQI(coordinate: Coordinate) async throws -> Int?
}
