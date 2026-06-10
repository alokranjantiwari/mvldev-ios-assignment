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
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(store.state.locations.enumerated()), id: \.element.id) { index, pin in
                            if index > 0 {
                                Divider()
                            }
                            HStack(spacing: DesignSystem.headerTitleGap) {
                                Text(index < rowLabels.count ? rowLabels[index] : "\(index + 1)")
                                    .font(DesignSystem.historyListFont())
                                    .foregroundStyle(.black)
                                    .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)
                                Text(pin.displayName)
                                    .font(DesignSystem.historyListFont())
                                    .foregroundStyle(.black)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Spacer(minLength: 0)
                            }
                            .frame(height: DesignSystem.historyPairCellHeight / 2)
                            .padding(.horizontal, DesignSystem.screenHPad)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.dispatch(.locationSelected(pin))
                            }
                        }
                    }
                }
            }
        }
        .background(DesignSystem.screenBg)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.dispatch(.appeared)
            store.onSelected = { [weak coordinator] pin, slot in
                guard let coordinator else { return }
                coordinator.mapStore.dispatch(.locationUpdated(pin, slot))
                coordinator.mapStore.dispatch(.mapMoved(pin.coordinate))
                coordinator.popToRoot()
            }
        }
    }
}
