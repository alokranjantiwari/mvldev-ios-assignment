import SwiftUI

// MARK: - Design tokens (colors, typography, layout constants)

enum DesignSystem {
    static let yellow        = Color(hex: "#FFC400")
    static let labelBg       = Color(hex: "#F2F5F7")
    static let aqiLabelColor = Color(hex: "#67696A")
    static let aqiValueColor = Color.black
    static let navBarBg      = Color.white
    static let bottomBg      = Color.white
    static let fieldBorder   = Color(hex: "#D1D5DB")

    static func titleFont(_ size: CGFloat = 20) -> Font {
        .custom("Pretendard-Bold", size: size)
    }

    static func bodyFont(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular)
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
    static let metadataLabelWidth: CGFloat  = 72   // "aqi" / "nickname" column — leading-aligned
    static let metadataLabelValueGap: CGFloat = 24 // horizontal gap label → value
    static let historyPairCellHeight: CGFloat = 96
    static let historyHeaderListGap: CGFloat  = 8
    static let bottomVHeight: CGFloat       = 56
    static let bottomVPad: CGFloat          = 32
    static let fieldToButtonSpacing: CGFloat = 32  // nickname field → V button (Screen 2)
    static let priceToButtonSpacing: CGFloat = 16  // price row → V button (Screen 3)
    static let listRowSpacing: CGFloat      = 16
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
