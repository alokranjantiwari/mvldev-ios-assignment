import SwiftUI

// MARK: - Screen 3: Booking Confirmation

struct BookingConfirmView: View {
    @ObservedObject var store: BookingConfirmStore
    @EnvironmentObject var coordinator: AppCoordinator
    /// True when the user pressed V to proceed to Screen 4.
    /// Prevents resetToMap() from firing on the onDisappear triggered by pushing Screen 4.
    @State private var proceededToHistory = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if store.state.isLoading {
                Spacer()
                ProgressView("Booking…")
                    .frame(maxWidth: .infinity)
                Spacer()
            } else if let record = store.state.bookingRecord {
                confirmedContent(record: record)
            } else if store.state.error != nil {
                errorContent
            }
        }
        .background(DesignSystem.screenBg)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            proceededToHistory = false
            store.dispatch(.appeared)
        }
        .onDisappear {
            if !proceededToHistory {
                coordinator.resetToMap()
            }
        }
        .alert("Error", isPresented: Binding(
            get: { store.state.error != nil },
            set: { if !$0 { store.dispatch(.clearError) } }
        )) {
            Button("Retry") { store.dispatch(.retry) }
            Button("Cancel", role: .cancel) {
                coordinator.resetToMap()
            }
        } message: {
            Text(store.state.error ?? "")
        }
    }

    private func confirmedContent(record: BookingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            BookingSummaryLocationSection(
                slot: "A",
                locationName: store.state.pinA.address,
                aqi: record.locationA.aqi,
                nickname: store.state.pinA.nickname
            )

            Divider()
                .padding(.horizontal, DesignSystem.screenHPad)

            BookingSummaryLocationSection(
                slot: "B",
                locationName: store.state.pinB.address,
                aqi: record.locationB.aqi,
                nickname: store.state.pinB.nickname
            )

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: DesignSystem.priceToButtonSpacing) {
                HStack {
                    Text("price")
                        .font(DesignSystem.bodyFont())
                        .foregroundStyle(DesignSystem.aqiLabelColor)
                    Spacer()
                    Text(priceFormatted(record.price))
                        .font(DesignSystem.metadataValueFont())
                        .foregroundStyle(.black)
                }

                PrimaryVButton(title: "V") {
                    proceededToHistory = true
                    coordinator.push(.bookingHistory)
                }
            }
            .padding(.horizontal, DesignSystem.screenHPad)
            .padding(.bottom, DesignSystem.bottomVPad)
        }
    }

    private var errorContent: some View {
        VStack(spacing: DesignSystem.errorStateSpacing) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: DesignSystem.errorIconSize))
                .foregroundStyle(DesignSystem.secondaryLabel)
            Text("Booking failed")
                .font(.headline)
            Text(store.state.error ?? "")
                .font(.subheadline)
                .foregroundStyle(DesignSystem.secondaryLabel)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DesignSystem.errorTextHPad)
            PrimaryVButton(title: "Retry") {
                store.dispatch(.retry)
            }
            .padding(.horizontal, DesignSystem.screenHPad)
            Spacer()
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
