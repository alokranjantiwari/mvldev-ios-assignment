import Foundation

/// Infrastructure-layer protocol for booking API calls.
/// POST /books and GET /books?year=X&month=Y
protocol BookingServiceProtocol: Sendable {
    func createBooking(request: PostBooksRequest) async throws -> PostBooksResponse
    func fetchBookings(year: Int, month: Int) async throws -> [BookRecordDTO]
}

// MARK: - POST /books

/// Exact request body per assignment spec
struct PostBooksRequest: Encodable, Sendable {
    let a: BookLocationDTO
    let b: BookLocationDTO
}

/// Exact response body per assignment spec
struct PostBooksResponse: Decodable, Sendable {
    let a: BookLocationDTO
    let b: BookLocationDTO
    let price: Double
}

struct BookLocationDTO: Codable, Sendable {
    let latitude: Double
    let longitude: Double
    let aqi: Int
    let name: String
}

// MARK: - GET /books

struct BookRecordDTO: Decodable, Sendable {
    let a: BookLocationDTO
    let b: BookLocationDTO
    let price: Double
}
