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
        // Echo back A and B with a fixed price — matches assignment spec
        return PostBooksResponse(a: request.a, b: request.b, price: 10000)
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

private enum MockBookingData {
    static let records: [BookRecordDTO] = [
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.564, longitude: 127.001, aqi: 30, name: "서울 A 위치"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 40, name: "서울 B 위치"),
            price: 10000
        ),
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.577, longitude: 127.033, aqi: 50, name: "서울 C 위치"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 60, name: "서울 D 위치"),
            price: 20000
        ),
        BookRecordDTO(
            a: BookLocationDTO(latitude: 37.564, longitude: 126.978, aqi: 75, name: "서울 E 위치"),
            b: BookLocationDTO(latitude: 37.551, longitude: 126.988, aqi: 88, name: "서울 F 위치"),
            price: 15000
        )
    ]
}
