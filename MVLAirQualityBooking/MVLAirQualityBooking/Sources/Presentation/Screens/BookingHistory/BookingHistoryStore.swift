import Foundation

// MARK: - State

struct BookingHistoryState: Equatable {
    var bookings: [BookingRecord] = []
    var isLoading: Bool = false
    var error: String? = nil

    // Computed from bookings — always in sync, no separate state needed
    var totalCount: Int { bookings.count }
    var totalPrice: Double { bookings.reduce(0) { $0 + $1.price } }
}

// MARK: - Action

enum BookingHistoryAction {
    /// Called every time the screen appears — always reloads
    case appeared
    case bookingsLoaded([BookingRecord])
    case loadFailed(String)
    /// User tapped a row — navigate to Screen 1 prefilled
    case rowTapped(BookingRecord)
    case clearError
}

// MARK: - Store

@MainActor
final class BookingHistoryStore: ObservableObject {
    @Published private(set) var state = BookingHistoryState()

    private let bookingRepository: BookingRepositoryProtocol
    private var loadTask: Task<Void, Never>?

    /// Called by coordinator when a row is tapped
    var onRowTapped: ((BookingRecord) -> Void)?

    init(bookingRepository: BookingRepositoryProtocol) {
        self.bookingRepository = bookingRepository
    }

    func dispatch(_ action: BookingHistoryAction) {
        switch action {

        case .appeared:
            // Always reload — user may arrive here multiple times in a session
            loadTask?.cancel()
            state.isLoading = true
            state.error = nil
            let now = Date()
            let calendar = Calendar.current
            let year  = calendar.component(.year,  from: now)
            let month = calendar.component(.month, from: now)
            loadTask = Task { [weak self] in
                guard let self else { return }
                do {
                    let records = try await self.bookingRepository.fetchBookings(
                        year: year, month: month
                    )
                    guard !Task.isCancelled else { return }
                    self.dispatch(.bookingsLoaded(records))
                } catch {
                    guard !Task.isCancelled else { return }
                    self.dispatch(.loadFailed(error.localizedDescription))
                }
            }

        case .bookingsLoaded(let records):
            state.isLoading = false
            state.bookings = records

        case .loadFailed(let msg):
            state.isLoading = false
            state.error = msg

        case .rowTapped(let record):
            onRowTapped?(record)

        case .clearError:
            state.error = nil
        }
    }
}
