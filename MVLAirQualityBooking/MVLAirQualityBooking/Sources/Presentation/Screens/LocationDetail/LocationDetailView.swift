import SwiftUI

// MARK: - Screen 2: Location Detail + Nickname

struct LocationDetailView: View {
    @ObservedObject var store: LocationDetailStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: DesignSystem.locationDetailRowSpacing) {
                LocationSectionHeader(
                    slot: store.state.slot.rawValue,
                    title: store.state.pin.address
                )

                AQIDetailRow(value: store.state.pin.aqi)

                if let nickname = store.state.pin.nickname, !nickname.isEmpty {
                    LocationMetadataRow(label: "nickname", value: nickname)
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: DesignSystem.fieldToButtonSpacing) {
                nicknameField
                PrimaryVButton(title: "V") {
                    store.dispatch(.confirmTapped)
                    coordinator.pop()
                }
            }
            .padding(.horizontal, DesignSystem.screenHPad)
            .padding(.bottom, DesignSystem.bottomVPad)
        }
        .background(DesignSystem.screenBg)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.onConfirm = { [weak coordinator] pin, slot in
                coordinator?.mapStore.dispatch(.locationUpdated(pin, slot))
            }
        }
    }

    private var nicknameField: some View {
        VStack(alignment: .leading, spacing: DesignSystem.fieldErrorSpacing) {
            TextField("nickname", text: Binding(
                get: { store.state.nickname },
                set: { store.dispatch(.nicknameChanged($0)) }
            ))
            .font(DesignSystem.bodyFont(16))
            .padding(.horizontal, DesignSystem.fieldPad)
            .padding(.vertical, DesignSystem.fieldPad)
            .overlay(
                RoundedRectangle(cornerRadius: DesignSystem.fieldCornerRadius)
                    .stroke(DesignSystem.fieldBorder, lineWidth: 1)
            )
            .submitLabel(.done)

            if let error = store.state.nicknameError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}
