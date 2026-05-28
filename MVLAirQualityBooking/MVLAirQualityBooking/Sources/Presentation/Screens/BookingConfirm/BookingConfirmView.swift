import SwiftUI

// MARK: - Screen 3: Booking Confirmation

struct BookingConfirmView: View {
    @ObservedObject var store: BookingConfirmStore
    @EnvironmentObject var coordinator: AppCoordinator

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
        .background(Color.white)
        .navigationBarTitleDisplayMode(.inline)
        .navigationChevronBack {
            coordinator.popToRoot()
            Task { @MainActor in
                coordinator.mapStore.dispatch(.reset)
            }
        }
        .onAppear {
            store.dispatch(.appeared)
        }
        .alert("Error", isPresented: Binding(
            get: { store.state.error != nil },
            set: { if !$0 { store.dispatch(.clearError) } }
        )) {
            Button("Retry") { store.dispatch(.retry) }
            Button("Cancel", role: .cancel) {
                coordinator.popToRoot()
                Task { @MainActor in coordinator.mapStore.dispatch(.reset) }
            }
        } message: {
            Text(store.state.error ?? "")
        }
    }

    private func confirmedContent(record: BookingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            pinSection(slot: "A", pin: store.state.pinA, location: record.locationA)
            pinSection(slot: "B", pin: store.state.pinB, location: record.locationB)

            Spacer(minLength: 0)

            // Bottom: price row (leading/trailing) then V button — mockup
            VStack(alignment: .leading, spacing: DesignSystem.priceToButtonSpacing) {
                HStack {
                    Text("price")
                        .font(DesignSystem.bodyFont())
                        .foregroundStyle(DesignSystem.aqiLabelColor)
                    Spacer()
                    Text(priceFormatted(record.price))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.black)
                }

                PrimaryVButton(title: "V") {
                    coordinator.push(.bookingHistory)
                }
            }
            .padding(.horizontal, DesignSystem.screenHPad)
            .padding(.bottom, DesignSystem.bottomVPad)
        }
    }

    private func pinSection(slot: String, pin: LocationPin, location: BookingLocation) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            LocationSectionHeader(slot: slot, title: pin.address)
            AQIDetailRow(value: location.aqi)
            if let nickname = pin.nickname, !nickname.isEmpty {
                DetailLabelRow(label: "nickname", value: nickname)
            }
        }
    }

    private var errorContent: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Booking failed")
                .font(.headline)
            Text(store.state.error ?? "")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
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
