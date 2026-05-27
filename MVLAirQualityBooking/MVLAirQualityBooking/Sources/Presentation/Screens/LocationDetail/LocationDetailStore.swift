import Foundation

// MARK: - State

struct LocationDetailState: Equatable {
    var pin: LocationPin
    var slot: LocationSlot
    var nickname: String = ""
    var nicknameError: String? = nil
}

// MARK: - Action

enum LocationDetailAction {
    case nicknameChanged(String)
    case confirmTapped
}

// MARK: - Store

@MainActor
final class LocationDetailStore: ObservableObject {
    @Published private(set) var state: LocationDetailState

    private let locationCache: LocationCache
    var onConfirm: ((LocationPin, LocationSlot) -> Void)?

    init(pin: LocationPin, slot: LocationSlot, locationCache: LocationCache) {
        self.state = LocationDetailState(
            pin: pin,
            slot: slot,
            nickname: pin.nickname ?? ""
        )
        self.locationCache = locationCache
    }

    func dispatch(_ action: LocationDetailAction) {
        switch action {

        case .nicknameChanged(let text):
            // Cap at 20 characters — show error while typing if over limit
            // but still allow the text field to show what was typed (up to 20)
            state.nickname = String(text.prefix(20))
            // Error shown only when user tries to type beyond 20 (text arrives before prefix)
            state.nicknameError = text.count > 20
                ? "Maximum 20 characters"
                : nil

        case .confirmTapped:
            let nickname = state.nickname.trimmingCharacters(in: .whitespaces)
            var updatedPin = state.pin
            updatedPin = LocationPin(
                id: updatedPin.id,
                coordinate: updatedPin.coordinate,
                aqi: updatedPin.aqi,
                address: updatedPin.address,
                nickname: nickname.isEmpty ? nil : nickname
            )
            state.pin = updatedPin
            // Persist nickname in cache
            Task { [weak self] in
                guard let self else { return }
                await self.locationCache.updateNickname(
                    nickname.isEmpty ? nil : nickname,
                    for: updatedPin.coordinate
                )
            }
            onConfirm?(updatedPin, state.slot)
        }
    }
}
