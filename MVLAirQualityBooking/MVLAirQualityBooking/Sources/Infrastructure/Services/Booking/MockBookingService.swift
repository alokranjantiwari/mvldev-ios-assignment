import Foundation

/// Mock booking service — simulates POST /books and GET /books.
/// Business logic is identical to real mode; only the transport differs.
final class MockBookingService: BookingServiceProtocol, Sendable {
    nonisolated(unsafe) var shouldFail: Bool = false

    func createBooking(request: PostBooksRequest) async throws -> PostBooksResponse {
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5s simulated latency
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        // Echo back A and B with a fixed price + generated booking ID — matches assignment spec
        return PostBooksResponse(
            id: "BK-\(UUID().uuidString.prefix(8).uppercased())",
            a: request.a,
            b: request.b,
            price: 10000
        )
    }

    func fetchBookings(year: Int, month: Int) async throws -> [BookRecordDTO] {
        try await Task.sleep(nanoseconds: 300_000_000)
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        return MockBookingData.records
    }
}

// MARK: - Mock History Data
// Records match the exact JSON shape from the assignment spec.
// Two spec-required records + one additional for richer testing.

private enum MockBookingData {
    static let records: [BookRecordDTO] = [
        // Record 1 — matches spec JSON structure (names in English for display)
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.564, longitude: 127.001, aqi: 30, name: "Seoul Location A"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 40, name: "Seoul Location B"),
            price: 10000
        ),
        // Record 2
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.577, longitude: 127.033, aqi: 50, name: "Seoul Location C"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 60, name: "Seoul Location D"),
            price: 20000
        ),
        // Record 3 — additional
        BookRecordDTO(
            a: BookLocationDTO(latitude: 37.564, longitude: 126.978, aqi: 75, name: "Seoul Location E"),
            b: BookLocationDTO(latitude: 37.551, longitude: 126.988, aqi: 88, name: "Seoul Location F"),
            price: 15000
        )
    ]
}
