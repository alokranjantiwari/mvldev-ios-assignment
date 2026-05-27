import SwiftUI

// MARK: - Screen 5: Cached Locations Picker
// Shown when user taps an empty A or B label on Screen 1.
// Spec: after selection OR back → reset Screen 1 to initial state, then apply selection.

struct CachedLocationsView: View {
    @ObservedObject var store: CachedLocationsStore
    @EnvironmentObject var coordinator: AppCoordinator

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
                }
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .navigationBarTitleDisplayMode(.inline)
        // Spec: "When returning to the first screen, reset the state and start from the initial state"
        // Override back button to reset map before popping
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    // Back without selection → reset Screen 1 to initial state
                    coordinator.resetToMap()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .foregroundStyle(.primary)
                }
            }
        }
        .onAppear {
            store.dispatch(.appeared)

            // Selection callback: reset map first, then set the chosen pin in the correct slot
            store.onSelected = { [weak coordinator] pin, slot in
                guard let coordinator else { return }
                // 1. Reset to initial state
                coordinator.mapStore.dispatch(.reset)
                // 2. Set the selected pin into the correct slot
                coordinator.mapStore.dispatch(.locationUpdated(pin, slot))
                // 3. Re-fetch live AQI for the selected location
                coordinator.mapStore.dispatch(.mapMoved(pin.coordinate))
                // 4. Navigate back to Screen 1
                coordinator.popToRoot()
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
