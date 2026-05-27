import Foundation

// MARK: - State

struct BookingConfirmState: Equatable {
    var pinA: LocationPin
    var pinB: LocationPin
    var bookingRecord: BookingRecord? = nil
    var isLoading: Bool = false
    var error: String? = nil
}

// MARK: - Action

enum BookingConfirmAction {
    /// Screen appeared — triggers POST /books if not already done
    case appeared
    /// Retry after failure
    case retry
    case bookingCreated(BookingRecord)
    case bookingFailed(String)
    case clearError
}

// MARK: - Store

@MainActor
final class BookingConfirmStore: ObservableObject {
    @Published private(set) var state: BookingConfirmState

    private let bookingRepository: BookingRepositoryProtocol
    private var bookingTask: Task<Void, Never>?

    init(pinA: LocationPin, pinB: LocationPin, bookingRepository: BookingRepositoryProtocol) {
        self.state = BookingConfirmState(pinA: pinA, pinB: pinB)
        self.bookingRepository = bookingRepository
    }

    func dispatch(_ action: BookingConfirmAction) {
        switch action {

        case .appeared:
            // Only call POST /books once — idempotent on re-appear
            guard state.bookingRecord == nil, !state.isLoading else { return }
            createBooking()

        case .retry:
            // Reset error and try again
            state.error = nil
            state.bookingRecord = nil
            createBooking()

        case .bookingCreated(let record):
            state.isLoading = false
            state.bookingRecord = record

        case .bookingFailed(let msg):
            state.isLoading = false
            state.error = msg

        case .clearError:
            state.error = nil
        }
    }

    // MARK: - Private

    private func createBooking() {
        state.isLoading = true
        bookingTask?.cancel()
        bookingTask = Task { [weak self] in
            guard let self else { return }
            do {
                let record = try await self.bookingRepository.createBooking(
                    pinA: self.state.pinA,
                    pinB: self.state.pinB
                )
                guard !Task.isCancelled else { return }
                self.dispatch(.bookingCreated(record))
            } catch {
                guard !Task.isCancelled else { return }
                self.dispatch(.bookingFailed(error.localizedDescription))
            }
        }
    }
}
