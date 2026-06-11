import SwiftUI
import MapKit
import CoreLocation

// MARK: - Screen 1: Map

struct MapView: View {
    @ObservedObject var store: MapStore
    @EnvironmentObject var coordinator: AppCoordinator
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        ZStack {
            MapRepresentable(
                centerCoordinate: store.state.centerCoordinate,
                onRegionChanged: { store.dispatch(.mapMoved($0)) }
            )
            .ignoresSafeArea()

            Image(asset: MVLAirQualityBookingAsset.Assets.iconPin)
                .resizable()
                .frame(width: DesignSystem.pinW, height: DesignSystem.pinH)
                .offset(y: -(DesignSystem.pinH / 2))
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                aqiBar
                Spacer()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomContainer
        }
        .onAppear {
            store.dispatch(.refreshCacheState)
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

    private var aqiBar: some View {
        HStack {
            Spacer()
            HStack(alignment: .center, spacing: DesignSystem.aqiSpacing) {
                Text("aqi")
                    .font(DesignSystem.titleFont())
                    .foregroundStyle(DesignSystem.aqiLabelColor)

                if store.state.isLoadingAQI {
                    ProgressView()
                        .scaleEffect(DesignSystem.aqiSpinnerScale)
                        .tint(DesignSystem.aqiValueColor)
                        .frame(width: DesignSystem.aqiSpinnerSize,
                               height: DesignSystem.aqiSpinnerSize)
                } else {
                    Text(store.state.currentAQI.map { "\($0)" } ?? "--")
                        .font(DesignSystem.titleFont())
                        .foregroundStyle(DesignSystem.aqiValueColor)
                }
            }
            .padding(.horizontal, DesignSystem.aqiPillHPad)
            .padding(.vertical, DesignSystem.aqiPillVPad)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.cornerRadius))
            .padding(.trailing, DesignSystem.labelHPad)
            .padding(.top, DesignSystem.aqiPillTopPad)
        }
        .frame(maxWidth: .infinity)
    }

    /// White panel pinned to the bottom edge; background fills through the home-indicator area.
    private var bottomContainer: some View {
        bottomPanel
            .frame(maxWidth: .infinity)
            .background {
                DesignSystem.bottomBg
                    .ignoresSafeArea(edges: .bottom)
            }
    }

    private var bottomPanel: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: DesignSystem.labelGap) {
                locationLabel(slot: .a, pin: store.state.locationA)
                    .frame(height: DesignSystem.labelH)
                locationLabel(slot: .b, pin: store.state.locationB)
                    .frame(height: DesignSystem.labelH)
            }
            .padding(.leading, DesignSystem.labelHPad)
            .padding(.trailing, DesignSystem.mapLabelToButtonGap)
            .padding(.top, DesignSystem.labelTopPad)
            .padding(.bottom, DesignSystem.labelBottomPad)

            vButton
                .frame(width: DesignSystem.vBtnWidth, height: DesignSystem.vBtnH)
                .padding(.top, DesignSystem.vBtnVPad)
                .padding(.bottom, DesignSystem.vBtnVPad)
                .padding(.trailing, DesignSystem.vBtnHPad)
        }
        .frame(height: DesignSystem.bottomPanelH, alignment: .top)
    }

    private func locationLabel(slot: LocationSlot, pin: LocationPin?) -> some View {
        Button {
            if let pin {
                coordinator.push(.locationDetail(pinID: pin.id, slot: slot))
            } else {
                coordinator.push(.cachedLocations(slot: slot))
            }
        } label: {
            HStack(spacing: DesignSystem.mapLabelLetterSpacing) {
                Text(slot.rawValue)
                    .font(DesignSystem.titleFont())
                    .foregroundStyle(.black)
                    .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)

                Text(pin?.displayName ?? "")
                    .font(DesignSystem.bodyFont())
                    .foregroundStyle(pin == nil ? Color(.tertiaryLabel) : Color(.label))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, DesignSystem.mapLabelHInnerPad)
            .background(DesignSystem.labelBg)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.cornerRadius))
        }
        .buttonStyle(.plain)
    }

    private var vButton: some View {
        Button { handleVButton() } label: {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.cornerRadius)
                    .fill(DesignSystem.yellow)
                if store.state.isSettingLocation {
                    ProgressView().tint(.black)
                } else {
                    Text(store.state.buttonTitle)
                        .font(DesignSystem.titleFont())
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
        }
        .disabled(store.state.isSettingLocation)
    }

    private func handleVButton() {
        switch store.state.buttonState {
        case .setA, .setB: store.dispatch(.setLocationTapped)
        case .book:         coordinator.push(.bookingConfirm)
        }
    }
}

// MARK: - MapKit UIViewRepresentable

struct MapRepresentable: UIViewRepresentable {
    let centerCoordinate: Coordinate
    let onRegionChanged: (Coordinate) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onRegionChanged: onRegionChanged) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.showsUserLocation = true
        map.isRotateEnabled = false
        // Set region before assigning delegate so the synchronous animated:false
        // callbacks don't fire into onRegionChanged during a SwiftUI view-update pass.
        map.setRegion(
            MKCoordinateRegion(center: centerCoordinate.clCoordinate,
                               latitudinalMeters: 2000, longitudinalMeters: 2000),
            animated: false
        )
        map.delegate = context.coordinator
        return map
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        guard !context.coordinator.isUserDragging else { return }
        let c = mapView.centerCoordinate
        if abs(c.latitude  - centerCoordinate.latitude)  > 0.0001 ||
           abs(c.longitude - centerCoordinate.longitude) > 0.0001 {
            context.coordinator.isProgrammaticMove = true
            mapView.setCenter(centerCoordinate.clCoordinate, animated: true)
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        let onRegionChanged: (Coordinate) -> Void
        var isUserDragging = false
        var isProgrammaticMove = false

        init(onRegionChanged: @escaping (Coordinate) -> Void) {
            self.onRegionChanged = onRegionChanged
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            // If we didn't initiate this change programmatically, the user is interacting.
            // Checking gesture recognizer state is unreliable in the simulator (mouse input),
            // so we infer user intent from whether we set isProgrammaticMove ourselves.
            if !isProgrammaticMove {
                isUserDragging = true
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            defer { isUserDragging = false; isProgrammaticMove = false }
            guard !isProgrammaticMove else { return }
            let coordinate = Coordinate(latitude: mapView.centerCoordinate.latitude,
                                        longitude: mapView.centerCoordinate.longitude)
            // Defer the store dispatch off the current run-loop tick.
            // regionDidChangeAnimated can fire synchronously inside updateUIView (e.g. when
            // the simulator runs animations instantly), which would mutate @Published state
            // during a SwiftUI view update and trigger the "undefined behavior" warning.
            DispatchQueue.main.async { [onRegionChanged] in
                onRegionChanged(coordinate)
            }
        }
    }
}

// MARK: - Location Manager

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onLocationReceived: ((Coordinate) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestPermissionAndLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:              manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse,
             .authorizedAlways:          manager.requestLocation()
        default:                         break
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.first else { return }
        let coord = Coordinate(latitude: loc.coordinate.latitude,
                               longitude: loc.coordinate.longitude)
        Task { @MainActor [weak self] in self?.onLocationReceived?(coord) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didFailWithError error: Error) {}
}
