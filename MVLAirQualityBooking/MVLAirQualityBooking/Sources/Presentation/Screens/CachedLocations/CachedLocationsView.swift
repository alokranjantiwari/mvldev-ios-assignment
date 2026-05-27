import SwiftUI

// MARK: - Screen 5: Cached Locations Picker

struct CachedLocationsView: View {
    @ObservedObject var store: CachedLocationsStore
    @EnvironmentObject var coordinator: AppCoordinator

    // Alphabetical labels for list rows per Figma (A, B, C, D, E, F...)
    private let rowLabels = ["A","B","C","D","E","F","G","H","I","J"]

    var body: some View {
        List {
            ForEach(Array(store.state.locations.enumerated()), id: \.element.id) { index, pin in
                HStack(spacing: 12) {
                    Text(index < rowLabels.count ? rowLabels[index] : "\(index + 1)")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 20)
                    Text(pin.displayName)
                        .font(.system(size: 14))
                        .lineLimit(1)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    store.dispatch(.locationSelected(pin))
                    coordinator.pop()
                }
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.dispatch(.appeared)
            store.onSelected = { [weak coordinator] pin, slot in
                coordinator?.mapStore.dispatch(.locationUpdated(pin, slot))
            }
        }
        .overlay {
            if store.state.locations.isEmpty {
                ContentUnavailableView(
                    "No Saved Locations",
                    systemImage: "mappin.slash",
                    description: Text("Set locations on the map first.")
                )
            }
        }
    }
}
