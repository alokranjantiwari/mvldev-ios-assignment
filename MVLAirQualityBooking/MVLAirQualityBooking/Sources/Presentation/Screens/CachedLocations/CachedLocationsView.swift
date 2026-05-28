import SwiftUI

// MARK: - Screen 5: Cached Locations Picker

struct CachedLocationsView: View {
    @ObservedObject var store: CachedLocationsStore
    @EnvironmentObject var coordinator: AppCoordinator

    private let rowLabels = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]

    var body: some View {
        Group {
            if store.state.locations.isEmpty {
                ContentUnavailableView(
                    "No Saved Locations",
                    systemImage: "mappin.slash",
                    description: Text("Set locations on the map first.")
                )
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: DesignSystem.listRowSpacing) {
                        ForEach(Array(store.state.locations.enumerated()), id: \.element.id) { index, pin in
                            HStack(spacing: 12) {
                                Text(index < rowLabels.count ? rowLabels[index] : "\(index + 1)")
                                    .font(DesignSystem.titleFont())
                                    .frame(width: 24, alignment: .leading)
                                Text(pin.displayName)
                                    .font(.system(size: 14, weight: .semibold))
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.dispatch(.locationSelected(pin))
                            }
                        }
                    }
                    .padding(.horizontal, DesignSystem.screenHPad)
                    .padding(.top, DesignSystem.sectionTopPad)
                }
            }
        }
        .background(Color.white)
        .navigationBarTitleDisplayMode(.inline)
        .navigationChevronBack {
            coordinator.resetToMap()
        }
        .onAppear {
            store.dispatch(.appeared)
            store.onSelected = { [weak coordinator] pin, slot in
                guard let coordinator else { return }
                coordinator.mapStore.dispatch(.reset)
                coordinator.mapStore.dispatch(.locationUpdated(pin, slot))
                coordinator.mapStore.dispatch(.mapMoved(pin.coordinate))
                coordinator.popToRoot()
            }
        }
    }
}
