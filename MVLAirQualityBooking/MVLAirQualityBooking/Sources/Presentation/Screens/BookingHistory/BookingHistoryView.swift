import SwiftUI

// MARK: - Screen 4: Booking History

struct BookingHistoryView: View {
    @ObservedObject var store: BookingHistoryStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                historySummaryHeader

                Rectangle()
                    .fill(DesignSystem.headerDeviderColor)
                    .frame(height: DesignSystem.historyHeaderDividerHeight)

                if store.state.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.emptyStateVPad)
                } else if store.state.bookings.isEmpty {
                    Text("No bookings this month")
                        .font(DesignSystem.bodyFont())
                        .foregroundStyle(DesignSystem.secondaryLabel)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.emptyStateVPad)
                } else {
                    ForEach(Array(store.state.bookings.enumerated()), id: \.element.id) { index, record in
                        if index > 0 {
                            Divider()
                        }
                        BookingHistoryPairRow(
                            locationAName: record.locationA.name,
                            locationAqi: record.locationA.aqi,
                            locationBName: record.locationB.name,
                            locationBqi: record.locationB.aqi,
                            price: record.price
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.dispatch(.rowTapped(record))
                        }
                    }
                }
            }
        }
        .background(DesignSystem.screenBg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(DesignSystem.screenBg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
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

    private var historySummaryHeader: some View {
        HStack(spacing: 0) {
            summaryColumn(title: "Total Count", value: "\(store.state.totalCount)")
            summaryColumn(title: "Total Price", value: priceFormatted(store.state.totalPrice))
        }
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.top, DesignSystem.historyHeaderTopPadding)
        .padding(.bottom, DesignSystem.historyHeaderBottomPadding)
        .frame(maxWidth: .infinity)
        .background(DesignSystem.screenBg)
    }

    private func summaryColumn(title: String, value: String) -> some View {
        VStack(spacing: DesignSystem.historySummaryLabelValueSpacing) {
            Text(title)
                .font(DesignSystem.historySummaryLabelFont())
                .foregroundStyle(DesignSystem.historySummaryLabelColor)
            Text(value)
                .font(DesignSystem.historySummaryValueFont())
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
