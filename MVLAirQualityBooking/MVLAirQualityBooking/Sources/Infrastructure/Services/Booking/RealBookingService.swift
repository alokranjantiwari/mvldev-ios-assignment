import Foundation

/// Real booking service — calls the actual backend when it exists.
/// Currently unused: no backend server is provided in this assignment.
/// To activate: replace MockBookingService() with RealBookingService()
/// in AppContainer(mode: .real).
///
/// The mock and real implementations are interchangeable because both
/// conform to BookingServiceProtocol — business logic is unaffected.
final class RealBookingService: BookingServiceProtocol, Sendable {
    private let httpClient: HTTPClientProtocol
    private let baseURL: String

    init(
        httpClient: HTTPClientProtocol = AlamofireHTTPClient(),
        baseURL: String = "https://api.your-backend.com"  // replace with real URL
    ) {
        self.httpClient = httpClient
        self.baseURL = baseURL
    }

    func createBooking(request: PostBooksRequest) async throws -> PostBooksResponse {
        // POST /books
        guard let url = URL(string: "\(baseURL)/books") else {
            throw HTTPClientError.networkError(underlying: URLError(.badURL))
        }
        // Note: HTTPClientProtocol currently only supports GET.
        // Extend it with a post() method when the backend is ready.
        // For now this is a placeholder that documents the intended integration.
        throw HTTPClientError.networkError(underlying: URLError(.unsupportedURL))
    }

    func fetchBookings(year: Int, month: Int) async throws -> [BookRecordDTO] {
        // GET /books?year=X&month=Y
        let urlString = "\(baseURL)/books?year=\(year)&month=\(month)"
        guard let url = URL(string: urlString) else {
            throw HTTPClientError.networkError(underlying: URLError(.badURL))
        }
        return try await httpClient.get(url: url, headers: [:])
    }
}
