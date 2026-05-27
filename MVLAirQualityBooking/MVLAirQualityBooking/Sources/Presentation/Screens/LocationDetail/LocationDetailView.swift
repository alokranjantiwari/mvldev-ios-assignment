import SwiftUI

// MARK: - Screen 2: Location Detail + Nickname

struct LocationDetailView: View {
    @ObservedObject var store: LocationDetailStore
    @EnvironmentObject var coordinator: AppCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // MARK: Header — slot letter + location name
            HStack(alignment: .top, spacing: 12) {
                Text(store.state.slot.rawValue)
                    .font(.system(size: 20, weight: .bold))
                Text(store.state.pin.address)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)

            Divider()

            // MARK: AQI row
            infoRow(label: "aqi", value: "\(store.state.pin.aqi)")

            Divider()

            // MARK: Current nickname row (shown only when already set)
            if let nickname = store.state.pin.nickname, !nickname.isEmpty {
                infoRow(label: "nickname", value: nickname)
                Divider()
            }

            // MARK: Nickname text field
            VStack(alignment: .leading, spacing: 4) {
                TextField("nickname", text: Binding(
                    get: { store.state.nickname },
                    set: { store.dispatch(.nicknameChanged($0)) }
                ))
                .font(.system(size: 16))
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .submitLabel(.done)

                if let error = store.state.nicknameError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 20)
                }
            }
            .padding(.top, 8)

            Spacer()

            // MARK: V button — confirm (nickname optional, can skip)
            Button {
                // 1. Persist nickname + update pin in store
                store.dispatch(.confirmTapped)
                // 2. Navigate back — MapStore already updated via onConfirm callback
                coordinator.pop()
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
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Wire callback so confirmed pin flows back to MapStore
            store.onConfirm = { [weak coordinator] pin, slot in
                coordinator?.mapStore.dispatch(.locationUpdated(pin, slot))
            }
        }
    }

    // MARK: - Info Row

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
        .padding(.vertical, 14)
    }
}
