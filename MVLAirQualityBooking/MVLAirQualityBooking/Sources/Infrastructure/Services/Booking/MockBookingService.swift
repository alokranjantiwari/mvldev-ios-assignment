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
// Loaded from MockBookings.json — exact JSON from the assignment spec.

private enum MockBookingData {
    static let records: [BookRecordDTO] = {
        guard let url = Bundle.main.url(forResource: "MockBookings", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([BookRecordDTO].self, from: data)
        else { return [] }
        return decoded
    }()
}
