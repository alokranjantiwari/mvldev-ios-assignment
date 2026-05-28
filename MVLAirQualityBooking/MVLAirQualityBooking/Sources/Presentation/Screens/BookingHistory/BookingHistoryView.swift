import SwiftUI

// MARK: - Screen 4: Booking History

struct BookingHistoryView: View {
    @ObservedObject var store: BookingHistoryStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                summaryColumn(title: "Total Count", value: "\(store.state.totalCount)")
                summaryColumn(title: "Total Price", value: priceFormatted(store.state.totalPrice))
            }
            .padding(.vertical, 24)

            Divider()

            if store.state.isLoading {
                Spacer()
                ProgressView()
                Spacer()
            } else if store.state.bookings.isEmpty {
                Spacer()
                Text("No bookings this month")
                    .font(DesignSystem.bodyFont())
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(store.state.bookings.enumerated()), id: \.element.id) { index, record in
                            if index > 0 {
                                Divider()
                            }
                            BookingHistoryPairRow(
                                locationAName: record.locationA.name,
                                locationBName: record.locationB.name
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.dispatch(.rowTapped(record))
                            }
                        }
                    }
                    .padding(.top, DesignSystem.historyHeaderListGap)
                }
            }
        }
        .background(Color.white)
        .navigationBarTitleDisplayMode(.inline)
        .navigationChevronBack {
            coordinator.pop()
        }
        .onAppear {
            store.dispatch(.appeared)
            store.onRowTapped = { [weak coordinator] record in
                coordinator?.mapStore.dispatch(.prefillFromHistory(record))
                coordinator?.popToRoot()
            }
        }
        .alert("Error", isPresented: Binding(
            get: { store.state.error != nil },
            set: { if !$0 { store.dispatch(.clearError) } }
        )) {
            Button("OK") { store.dispatch(.clearError) }
        } message: {
            Text(store.state.error ?? "")
        }
    }

    private func summaryColumn(title: String, value: String) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(DesignSystem.aqiLabelColor)
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.black)
        }
        .frame(maxWidth: .infinity)
    }

    private func priceFormatted(_ price: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: price)) ?? "\(Int(price))"
    }
}
