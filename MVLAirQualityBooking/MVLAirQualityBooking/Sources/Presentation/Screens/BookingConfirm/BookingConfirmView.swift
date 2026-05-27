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
        .navigationBarTitleDisplayMode(.inline)
        // Custom back button — spec: back returns to initial state of Screen 1
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") {
                    coordinator.resetToMap()
                }
                .foregroundStyle(.primary)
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
            Button("Cancel", role: .cancel) { coordinator.resetToMap() }
        } message: {
            Text(store.state.error ?? "")
        }
    }

    // MARK: - Confirmed Content

    private func confirmedContent(record: BookingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {

            // Location A section
            locationSection(label: "A", location: record.locationA)
            Divider()

            // Location B section
            locationSection(label: "B", location: record.locationB)
            Divider()

            // Price row
            HStack {
                Text("price")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .frame(width: 80, alignment: .leading)
                Spacer()
                Text(priceFormatted(record.price))
                    .font(.system(size: 16, weight: .semibold))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            Spacer()

            // V button → Screen 4
            Button {
                coordinator.push(.bookingHistory)
            } label: {
                Text("V")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.yellow)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
    }

    // MARK: - Location Section

    private func locationSection(label: String, location: BookingLocation) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Text(label)
                    .font(.system(size: 20, weight: .bold))
                Text(location.name)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 8)

            infoRow(label: "aqi", value: "\(location.aqi)")
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)
            Text(value)
                .font(.system(size: 14, weight: .medium))
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    // MARK: - Error Content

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
            Button("Retry") { store.dispatch(.retry) }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.yellow)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 20)
            Spacer()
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
