import SwiftUI
import MapKit
import CoreLocation

// MARK: - Screen 1: Map

struct MapView: View {
    @ObservedObject var store: MapStore
    @EnvironmentObject var coordinator: AppCoordinator
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        ZStack(alignment: .center) {

            // MARK: Full-screen map (moves under the fixed pin)
            MapRepresentable(
                centerCoordinate: store.state.centerCoordinate,
                onRegionChanged: { coordinate in
                    store.dispatch(.mapMoved(coordinate))
                }
            )
            .ignoresSafeArea()

            // MARK: Fixed center pin — always at screen center
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.black)
                .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                // Offset up by half its height so the pin tip sits at center
                .offset(y: -20)

            // MARK: AQI badge — top right, respects safe area
            VStack {
                HStack {
                    Spacer()
                    AQIBadgeView(
                        aqi: store.state.currentAQI,
                        isLoading: store.state.isLoadingAQI
                    )
                    .padding(.trailing, 16)
                }
                .padding(.top, 60) // below status bar
                Spacer()
            }

            // MARK: Bottom panel — A/B labels + V button
            VStack {
                Spacer()
                bottomPanel
            }
        }
        .onAppear {
            // Wire location callback before requesting — avoids race condition
            locationManager.onLocationReceived = { [weak store] coord in
                store?.dispatch(.userLocationReceived(coord))
            }
            locationManager.requestPermissionAndLocation()
        }
        .alert("Error", isPresented: Binding(
            get: { store.state.error != nil },
            set: { if !$0 { store.dispatch(.clearError) } }
        )) {
            Button("OK") { store.dispatch(.clearError) }
        } message: {
            Text(store.state.error ?? "")
        }
        .navigationBarHidden(true)
    }

    // MARK: - Bottom Panel

    private var bottomPanel: some View {
        HStack(alignment: .center, spacing: 12) {
            // A and B labels stacked vertically
            VStack(spacing: 8) {
                locationLabel(slot: .a, pin: store.state.locationA)
                locationLabel(slot: .b, pin: store.state.locationB)
            }

            // V button — fixed width, right side
            vButton
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 32)
        .background(Color(.systemBackground).opacity(0.95))
    }

    // MARK: - Location Label

    private func locationLabel(slot: LocationSlot, pin: LocationPin?) -> some View {
        Button {
            // Spec: tap navigates to Screen 2 ONLY when address is set
            // Additional feature (Screen 5) is triggered when slot is empty
            if let pin {
                coordinator.push(.locationDetail(pinID: pin.id, slot: slot))
            } else {
                // Additional feature: show cached locations picker
                coordinator.push(.cachedLocations(slot: slot))
            }
        } label: {
            HStack(spacing: 8) {
                Text(slot.rawValue)
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 18, alignment: .leading)

                Text(pin?.displayName ?? "")
                    .font(.system(size: 14))
                    .foregroundStyle(pin == nil ? Color(.tertiaryLabel) : Color(.label))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        // Disable tap when no pin set AND no cached locations to show
        // (core spec: only navigate when address is displayed)
        .disabled(pin == nil && !store.state.hasCachedLocations)
    }

    // MARK: - V Button

    private var vButton: some View {
        Button {
            handleVButton()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.yellow)
                    .frame(width: 56, height: 56)

                if store.state.isSettingLocation {
                    ProgressView()
                        .tint(.black)
                } else {
                    Text(store.state.buttonTitle)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .disabled(store.state.isSettingLocation)
    }

    // MARK: - V Button Handler

    private func handleVButton() {
        switch store.state.buttonState {
        case .setA, .setB:
            store.dispatch(.setLocationTapped)
        case .book:
            // Both pins guaranteed non-nil when buttonState == .book
            coordinator.push(.bookingConfirm)
        }
    }
}

// MARK: - AQI Badge

struct AQIBadgeView: View {
    let aqi: Int?
    let isLoading: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text("aqi")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            if isLoading {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 20, height: 20)
            } else {
                Text(aqi.map { "\($0)" } ?? "--")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemBackground).opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
    }
}

// MARK: - MapKit UIViewRepresentable

struct MapRepresentable: UIViewRepresentable {
    let centerCoordinate: Coordinate
    let onRegionChanged: (Coordinate) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onRegionChanged: onRegionChanged)
    }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.isRotateEnabled = false
        // Set initial region — will be overridden when user location arrives
        let region = MKCoordinateRegion(
            center: centerCoordinate.clCoordinate,
            latitudinalMeters: 2000,
            longitudinalMeters: 2000
        )
        map.setRegion(region, animated: false)
        return map
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Guard: only re-center when the coordinator is NOT currently handling
        // a user drag — prevents the feedback loop where our setCenter triggers
        // regionDidChangeAnimated which triggers another mapMoved dispatch.
        guard !context.coordinator.isUserDragging else { return }

        let current = mapView.centerCoordinate
        let latDelta = abs(current.latitude  - centerCoordinate.latitude)
        let lngDelta = abs(current.longitude - centerCoordinate.longitude)

        // Only move if the difference is meaningful (> ~11m at equator)
        if latDelta > 0.0001 || lngDelta > 0.0001 {
            context.coordinator.isProgrammaticMove = true
            mapView.setCenter(centerCoordinate.clCoordinate, animated: true)
        }
    }

    // MARK: Coordinator

    final class Coordinator: NSObject, MKMapViewDelegate {
        let onRegionChanged: (Coordinate) -> Void
        var isUserDragging = false
        var isProgrammaticMove = false

        init(onRegionChanged: @escaping (Coordinate) -> Void) {
            self.onRegionChanged = onRegionChanged
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            // Detect user-initiated drag vs programmatic move
            if let view = mapView.subviews.first,
               view.gestureRecognizers?.contains(where: { $0.state == .began || $0.state == .changed }) == true {
                isUserDragging = true
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            defer {
                isUserDragging = false
                isProgrammaticMove = false
            }
            // Skip reporting back if this was our own programmatic setCenter call
            guard !isProgrammaticMove else { return }

            let center = mapView.centerCoordinate
            onRegionChanged(Coordinate(latitude: center.latitude, longitude: center.longitude))
        }
    }
}

// MARK: - Location Manager

/// Handles CLLocationManager lifecycle.
/// Requests permission first, then requests a single location fix.
/// On first launch the permission dialog appears; subsequent launches
/// go straight to location request.
@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onLocationReceived: ((Coordinate) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Call this once on view appear.
    /// Requests authorization first; location is requested in the delegate
    /// callback once permission is granted.
    func requestPermissionAndLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:
            // Will trigger locationManagerDidChangeAuthorization when user responds
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            // Spec: "You do not need to handle the case where the user denies"
            break
        }
    }

    // Called when user responds to the permission dialog
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            default:
                break
            }
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let loc = locations.first else { return }
        let coord = Coordinate(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
        Task { @MainActor [weak self] in
            self?.onLocationReceived?(coord)
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        // Spec: no need to handle denial — silently keep default coordinate
    }
}
