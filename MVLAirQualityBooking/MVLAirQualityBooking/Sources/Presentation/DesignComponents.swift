import SwiftUI
import UIKit

// MARK: - Navigation

/// Chevron + "Back" in a material pill (system-style glass back).
struct NavigationBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.backButtonIconSpacing) {
                Image(systemName: "chevron.left")
                    .font(DesignSystem.backButtonFont())
                Text("Back")
                    .font(DesignSystem.backButtonLabelFont())
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, DesignSystem.backButtonHPad)
            .padding(.vertical, DesignSystem.backButtonVPad)
            .background {
                Capsule()
                    .fill(.thinMaterial)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
    }
}

extension View {
    func navigationBack(action: @escaping () -> Void) -> some View {
        navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationBackButton(action: action)
                }
            }
    }

    /// Disables edge-swipe back when a custom back action has side effects (e.g. map reset).
    func navigationInteractivePopDisabled(_ disabled: Bool = true) -> some View {
        background(NavigationInteractivePopDisabled(disabled: disabled))
    }
}

/// Disables the navigation edge-swipe when a custom back action has side effects.
private struct NavigationInteractivePopDisabled: UIViewControllerRepresentable {
    let disabled: Bool

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        DispatchQueue.main.async {
            guard let nav = uiViewController.navigationController else { return }
            nav.interactivePopGestureRecognizer?.isEnabled = !disabled
        }
    }

    static func dismantleUIViewController(_ uiViewController: UIViewController, coordinator: ()) {
        DispatchQueue.main.async {
            uiViewController.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        }
    }
}

// MARK: - Reusable UI components (uses DesignSystem tokens)

struct PrimaryVButton: View {
    let title: String
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.cornerRadius)
                    .fill(DesignSystem.yellow)
                if isLoading {
                    ProgressView().tint(.black)
                } else {
                    Text(title)
                        .font(DesignSystem.titleFont())
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: DesignSystem.bottomVHeight)
        }
        .disabled(isLoading)
    }
}

struct AQIDetailRow: View {
    let value: Int

    var body: some View {
        LocationMetadataRow(label: "aqi", value: "\(value)")
    }
}

struct LocationSectionHeader: View {
    let slot: String
    let title: String

    var body: some View {
        HStack(alignment: .top, spacing: DesignSystem.headerTitleGap) {
            Text(slot)
                .font(DesignSystem.locationHeaderFont())
                .foregroundStyle(.black)
                .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)
            Text(title)
                .font(DesignSystem.locationHeaderFont())
                .foregroundStyle(.black)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.top, DesignSystem.sectionTopPad)
    }
}

struct LocationMetadataRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignSystem.metadataLabelValueGap) {
            Text(label)
                .font(DesignSystem.metadataLabelFont())
                .foregroundStyle(DesignSystem.aqiLabelColor)
                .frame(width: DesignSystem.metadataLabelWidth, alignment: .leading)
            Text(value)
                .font(DesignSystem.metadataValueFont())
                .foregroundStyle(.black)
            Spacer(minLength: 0)
        }
        .padding(.leading, DesignSystem.detailIndent)
        .padding(.trailing, DesignSystem.screenHPad)
    }
}

// MARK: - Screen 3 — booking summary location block (mockup-aligned)

struct BookingSummaryLocationSection: View {
    let slot: String
    let locationName: String
    let aqi: Int
    let nickname: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.locationDetailRowSpacing) {
            HStack(alignment: .top, spacing: DesignSystem.headerTitleGap) {
                Text(slot)
                    .font(DesignSystem.locationHeaderFont())
                    .foregroundStyle(.black)
                    .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)
                Text(locationName)
                    .font(DesignSystem.locationHeaderFont())
                    .foregroundStyle(.black)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }

            LocationMetadataRow(label: "aqi", value: "\(aqi)")

            if let nickname, !nickname.isEmpty {
                LocationMetadataRow(label: "nickname", value: nickname)
            }
        }
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.vertical, DesignSystem.sectionVPad)
    }
}

// MARK: - Screen 4 — history record cell (A + B location info + price)

struct BookingHistoryPairRow: View {
    let locationAName: String
    let locationAqi: Int
    let locationBName: String
    let locationBqi: Int
    let price: Double

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.historyRowInnerSpacing) {
            locationLine(slot: "A", name: locationAName, aqi: locationAqi)
            locationLine(slot: "B", name: locationBName, aqi: locationBqi)
            HStack {
                Spacer()
                Text(priceFormatted(price))
                    .font(DesignSystem.historyPriceFont())
                    .foregroundStyle(.black)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.vertical, DesignSystem.historyRowVPad)
    }

    private func locationLine(slot: String, name: String, aqi: Int) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.headerTitleGap) {
            Text(slot)
                .font(DesignSystem.historyListFont())
                .foregroundStyle(.black)
                .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)
            Text(name)
                .font(DesignSystem.historyListFont())
                .foregroundStyle(.black)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: DesignSystem.headerTitleGap)
            Text("aqi \(aqi)")
                .font(DesignSystem.bodyFont(13))
                .foregroundStyle(DesignSystem.aqiLabelColor)
        }
    }

    private func priceFormatted(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
    }
}
