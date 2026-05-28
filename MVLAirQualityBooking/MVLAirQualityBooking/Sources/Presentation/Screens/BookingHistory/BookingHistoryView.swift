import SwiftUI

// MARK: - Screen 4: Booking History

struct BookingHistoryView: View {
    @ObservedObject var store: BookingHistoryStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                summaryColumn(title: "Total Count", value: "\(store.state.totalCount)")
                Divider().frame(height: 40)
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
                                    .padding(.horizontal, DesignSystem.screenHPad)
                            }
                            BookingHistoryRow(record: record)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    store.dispatch(.rowTapped(record))
                                }
                        }
                    }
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
                .foregroundStyle(.secondary)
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

// MARK: - History Row

struct BookingHistoryRow: View {
    let record: BookingRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.locationA.name)
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(2)
            Text(record.locationB.name)
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(2)
            Text(priceFormatted(record.price))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DesignSystem.aqiLabelColor)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.vertical, DesignSystem.listRowSpacing)
    }

    private func priceFormatted(_ price: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: price)) ?? "\(Int(price))"
    }
}
