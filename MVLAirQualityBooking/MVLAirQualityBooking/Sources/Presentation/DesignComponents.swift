import SwiftUI

// MARK: - Navigation

/// Chevron-only back control (matches system `<` without "Back" label / glass pill).
struct NavigationChevronBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension View {
    func navigationChevronBack(action: @escaping () -> Void) -> some View {
        navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationChevronBackButton(action: action)
                }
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
                RoundedRectangle(cornerRadius: 8)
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
        HStack(spacing: 6) {
            Text("aqi")
                .font(DesignSystem.titleFont())
                .foregroundStyle(DesignSystem.aqiLabelColor)
            Text("\(value)")
                .font(DesignSystem.titleFont())
                .foregroundStyle(DesignSystem.aqiValueColor)
        }
        .padding(.leading, DesignSystem.detailIndent)
        .padding(.trailing, DesignSystem.screenHPad)
        .padding(.bottom, 12)
    }
}

struct LocationSectionHeader: View {
    let slot: String
    let title: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(slot)
                .font(DesignSystem.titleFont())
                .foregroundStyle(.black)
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.top, DesignSystem.sectionTopPad)
        .padding(.bottom, 8)
    }
}

struct DetailLabelRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
                .font(DesignSystem.bodyFont())
                .foregroundStyle(DesignSystem.aqiLabelColor)
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.black)
        }
        .padding(.leading, DesignSystem.detailIndent)
        .padding(.trailing, DesignSystem.screenHPad)
        .padding(.bottom, 8)
    }
}

// MARK: - Screen 3 — booking summary location block (mockup-aligned)

/// Leading-aligned label column + value column; metadata sits under location name.
struct MetadataPairRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignSystem.metadataLabelValueGap) {
            Text(label)
                .font(DesignSystem.bodyFont())
                .foregroundStyle(DesignSystem.aqiLabelColor)
                .frame(width: DesignSystem.metadataLabelWidth, alignment: .leading)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DesignSystem.aqiValueColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct BookingSummaryLocationSection: View {
    let slot: String
    let locationName: String
    let aqi: Int
    let nickname: String?

    var body: some View {
        HStack(alignment: .top, spacing: DesignSystem.headerTitleGap) {
            Text(slot)
                .font(DesignSystem.titleFont())
                .foregroundStyle(.black)
                .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                Text(locationName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    MetadataPairRow(label: "aqi", value: "\(aqi)")
                    if let nickname, !nickname.isEmpty {
                        MetadataPairRow(label: "nickname", value: nickname)
                    }
                }
            }
        }
        .padding(.horizontal, DesignSystem.screenHPad)
        .padding(.vertical, 16)
    }
}

// MARK: - Screen 4 — history pair cell (A + B, 96pt tall)

struct BookingHistoryPairRow: View {
    let locationAName: String
    let locationBName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            pairLine(slot: "A", name: locationAName)
            pairLine(slot: "B", name: locationBName)
        }
        .frame(height: DesignSystem.historyPairCellHeight, alignment: .center)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignSystem.screenHPad)
    }

    private func pairLine(slot: String, name: String) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.headerTitleGap) {
            Text(slot)
                .font(DesignSystem.titleFont(14))
                .foregroundStyle(.black)
                .frame(width: DesignSystem.slotLetterWidth, alignment: .leading)
            Text(name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.black)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity)
    }
}
