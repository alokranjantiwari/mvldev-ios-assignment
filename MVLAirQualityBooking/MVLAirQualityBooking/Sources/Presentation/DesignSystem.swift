import SwiftUI

// MARK: - Design tokens (colors, typography, layout constants)

enum DesignSystem {
    static let yellow        = Color(hex: "#FFC400")
    static let labelBg       = Color(hex: "#F2F5F7")
    static let aqiLabelColor = Color(hex: "#67696A")
    static let aqiValueColor = Color.black
    static let navBarBg      = Color.white
    static let bottomBg      = Color.white
    static let screenBg      = Color.white
    static let fieldBorder   = Color(hex: "#D1D5DB")
    static let headerDeviderColor   = Color(hex: "#E8EBED")
    static let historySummaryLabelColor = Color(hex: "#7C7E80")
    static let secondaryLabel = Color(.secondaryLabel)

    /// Screen 4 summary header spacing (scrolls with list).
    static let historyHeaderTopPadding: CGFloat = 8
    static let historyHeaderBottomPadding: CGFloat = 20
    /// Inset on the left column so “Total Count” clears the glass Back button.
    static let historyHeaderLeadingClearance: CGFloat = 52
    static let historyHeaderTrailingPadding: CGFloat = 16
    static let historyHeaderDividerHeight: CGFloat = 8
    static let historySummaryLabelValueSpacing: CGFloat = 8

    static func titleFont(_ size: CGFloat = 20) -> Font {
        .system(size: size, weight: .bold)
    }

    static func historyListFont() -> Font {
        .system(size: 18, weight: .bold)
    }

    static func historyPriceFont() -> Font {
        .system(size: 15, weight: .semibold)
    }

    /// Screen 4 — "Total Count" / "Total Price" labels.
    static func historySummaryLabelFont() -> Font {
        .system(size: 18, weight: .bold)
    }

    /// Screen 4 — total count / price values.
    static func historySummaryValueFont() -> Font {
        .system(size: 24, weight: .bold)
    }

    /// Screen 2/3 — slot letter + location name.
    static func locationHeaderFont() -> Font {
        .system(size: 24, weight: .bold)
    }

    /// Screen 2/3 — aqi / nickname labels.
    static func metadataLabelFont() -> Font {
        .system(size: 16, weight: .bold)
    }

    /// Screen 2/3 — aqi / nickname values.
    static func metadataValueFont() -> Font {
        .system(size: 18, weight: .bold)
    }

    static func bodyFont(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular)
    }

    /// Back button chevron + label.
    static func backButtonFont() -> Font {
        .system(size: 17, weight: .semibold)
    }

    static func backButtonLabelFont() -> Font {
        .system(size: 17)
    }

    static let aqiBarH: CGFloat           = 60
    static let bottomContainerH: CGFloat  = 202
    static let bottomPanelH: CGFloat      = 168
    static let labelH: CGFloat            = 64
    static let labelTopPad: CGFloat       = 18
    static let labelHPad: CGFloat         = 16
    static let labelGap: CGFloat          = 8
    static let labelBottomPad: CGFloat    = 18
    static let vBtnH: CGFloat             = 136
    static let vBtnVPad: CGFloat          = 18
    static let vBtnHPad: CGFloat          = 16
    static let vBtnWidth: CGFloat         = 80
    static let pinW: CGFloat              = 32
    static let pinH: CGFloat              = 54
    static let screenHPad: CGFloat        = 20
    static let sectionTopPad: CGFloat     = 24
    static let detailIndent: CGFloat        = 32
    static let slotLetterWidth: CGFloat     = 20
    static let headerTitleGap: CGFloat      = 12
    /// Vertical gap between location name, aqi, and nickname rows.
    static let locationDetailRowSpacing: CGFloat = 12
    static let metadataLabelValueGap: CGFloat = 24
    /// Fixed column width for aqi/nickname labels so value sits close, not pushed to screen edge.
    static let metadataLabelWidth: CGFloat = 110
    static let historyPairCellHeight: CGFloat = 96
    static let historyRowVPad: CGFloat        = 12
    static let historyRowInnerSpacing: CGFloat = 4
    static let historyHeaderListGap: CGFloat  = 8
    static let bottomVHeight: CGFloat       = 56
    static let bottomVPad: CGFloat          = 32
    static let fieldToButtonSpacing: CGFloat = 32  // nickname field → V button (Screen 2)
    static let priceToButtonSpacing: CGFloat = 16  // price row → V button (Screen 3)
    static let listRowSpacing: CGFloat      = 16

    // Corner radii
    static let cornerRadius: CGFloat        = 8   // buttons, label cards, AQI pill
    static let fieldCornerRadius: CGFloat   = 4   // text field border

    // Back button (DesignComponents)
    static let backButtonIconSpacing: CGFloat = 4
    static let backButtonHPad: CGFloat      = 12
    static let backButtonVPad: CGFloat      = 7

    // Map — AQI floating pill
    static let aqiPillHPad: CGFloat         = 10
    static let aqiPillVPad: CGFloat         = 6
    static let aqiPillTopPad: CGFloat       = 12
    static let aqiSpacing: CGFloat          = 6   // between "aqi" text and value
    static let aqiSpinnerSize: CGFloat      = 24
    static let aqiSpinnerScale: CGFloat     = 0.75

    // Map — bottom A/B label cards
    static let mapLabelLetterSpacing: CGFloat = 10  // spacing between letter and name
    static let mapLabelHInnerPad: CGFloat   = 12    // horizontal inner padding of label card
    static let mapLabelToButtonGap: CGFloat = 8     // gap between labels VStack and V button

    // Text field (Screen 2)
    static let fieldPad: CGFloat            = 14    // horizontal + vertical inner padding
    static let fieldErrorSpacing: CGFloat   = 4     // gap between field and error text

    // Section block (Screen 3 A/B sections)
    static let sectionVPad: CGFloat         = 16

    // Empty / loading states
    static let emptyStateVPad: CGFloat      = 48

    // Error state (Screen 3 booking error)
    static let errorIconSize: CGFloat       = 40
    static let errorStateSpacing: CGFloat   = 20
    static let errorTextHPad: CGFloat       = 32
}

// MARK: - Color hex helper

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
