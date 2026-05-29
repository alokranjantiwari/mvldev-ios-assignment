import Foundation

/// Mock booking service — simulates POST /books and GET /books.
/// Session bookings created via POST are prepended to the static sample list on GET.
final class MockBookingService: BookingServiceProtocol, Sendable {
    nonisolated(unsafe) var shouldFail: Bool = false

    private let sessionStore = MockBookingSessionStore()

    func createBooking(request: PostBooksRequest) async throws -> PostBooksResponse {
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5s simulated latency
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        let response = PostBooksResponse(
            id: "BK-\(UUID().uuidString.prefix(8).uppercased())",
            a: request.a,
            b: request.b,
            price: 10000
        )
        await sessionStore.append(
            BookRecordDTO(a: response.a, b: response.b, price: response.price)
        )
        return response
    }

    func fetchBookings(year: Int, month: Int) async throws -> [BookRecordDTO] {
        try await Task.sleep(nanoseconds: 300_000_000)
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        let session = await sessionStore.all()
        return session + MockBookingData.records
    }
}

// MARK: - Session store

private actor MockBookingSessionStore {
    private var records: [BookRecordDTO] = []

    func append(_ record: BookRecordDTO) {
        records.insert(record, at: 0)
    }

    func all() -> [BookRecordDTO] {
        records
    }
}

// MARK: - Mock History Data
// Records match the exact JSON shape from the assignment spec.
// Two spec-required records + one additional for richer testing.

private enum MockBookingData {
    static let records: [BookRecordDTO] = [
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.564, longitude: 127.001, aqi: 30, name: "Seoul Location A"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 40, name: "Seoul Location B"),
            price: 10000
        ),
        BookRecordDTO(
            a: BookLocationDTO(latitude: 36.577, longitude: 127.033, aqi: 50, name: "Seoul Location C"),
            b: BookLocationDTO(latitude: 36.567, longitude: 127.000, aqi: 60, name: "Seoul Location D"),
            price: 20000
        ),
        BookRecordDTO(
            a: BookLocationDTO(latitude: 37.564, longitude: 126.978, aqi: 75, name: "Seoul Location E"),
            b: BookLocationDTO(latitude: 37.551, longitude: 126.988, aqi: 88, name: "Seoul Location F"),
            price: 15000
        )
    ]
}
