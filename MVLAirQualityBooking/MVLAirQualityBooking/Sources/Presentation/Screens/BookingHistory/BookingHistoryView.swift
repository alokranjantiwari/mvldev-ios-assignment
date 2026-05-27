import SwiftUI

// MARK: - Screen 4: Booking History

struct BookingHistoryView: View {
    @ObservedObject var store: BookingHistoryStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        VStack(spacing: 0) {

            // MARK: Header — total count + total price
            HStack(spacing: 0) {
                summaryColumn(title: "Total Count", value: "\(store.state.totalCount)")
                Divider().frame(height: 40)
                summaryColumn(title: "Total Price", value: priceFormatted(store.state.totalPrice))
            }
            .padding(.vertical, 20)

            Divider()

            // MARK: List
            if store.state.isLoading {
                Spacer()
                ProgressView()
                Spacer()
            } else if store.state.bookings.isEmpty {
                Spacer()
                Text("No bookings this month")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List(store.state.bookings) { record in
                    BookingHistoryRow(record: record)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.dispatch(.rowTapped(record))
                        }
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                }
                .listStyle(.plain)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Always reload — user may arrive here multiple times
            store.dispatch(.appeared)

            // Spec: row tap → navigate to Screen 1, prefill A+B, re-fetch AQI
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

    // MARK: - Summary Column

    private func summaryColumn(title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 28, weight: .bold))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Helpers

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
            locationLine(label: "A", name: record.locationA.name, aqi: record.locationA.aqi)
            locationLine(label: "B", name: record.locationB.name, aqi: record.locationB.aqi)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func locationLine(label: String, name: String, aqi: Int) -> some View {
        HStack(spacing: 10) {
            // Slot label
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .frame(width: 16, alignment: .leading)

            // Location name
            Text(name)
                .font(.system(size: 13))
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            // AQI value
            HStack(spacing: 3) {
                Text("aqi")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Text("\(aqi)")
                    .font(.system(size: 13, weight: .semibold))
            }
        }
    }
}
