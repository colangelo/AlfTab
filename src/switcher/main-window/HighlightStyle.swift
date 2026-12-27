import Foundation

/// How the selected window is highlighted, as set in Settings › Appearance › Highlight…: the stored preference
/// strings turned into clamped values the highlight layer draws. The defaults reproduce the original look (system
/// accent colour, 3 pt border, 20% fill, no glow, no glass, no dimming).
struct HighlightStyle: Equatable {
    struct RGB: Equatable {
        let red: Double
        let green: Double
        let blue: Double
    }

    /// nil: the system accent colour.
    var color: RGB?
    var borderWidth: Double
    /// Alpha of the selected window's fill; a hovered window gets half of it.
    var fill: Double
    /// 0...1: how strong the halo around the selected window is.
    var glow: Double
    var glass: Bool
    /// 0...1: how much the other windows fade.
    var dimOthers: Double

    static let maxBorderWidth = 10
    static let maxDimPercent = 80

    static let defaults = HighlightStyle(color: nil, borderWidth: 3, fill: 0.2, glow: 0, glass: false, dimOthers: 0)

    static func from(color: String, borderWidth: Int, fillPercent: Int, glowPercent: Int, glass: Bool, dimPercent: Int) -> HighlightStyle {
        HighlightStyle(color: parseHex(color),
                       borderWidth: Double(clamp(borderWidth, 0, maxBorderWidth)),
                       fill: Double(clamp(fillPercent, 0, 100)) / 100,
                       glow: Double(clamp(glowPercent, 0, 100)) / 100,
                       glass: glass,
                       dimOthers: Double(clamp(dimPercent, 0, maxDimPercent)) / 100)
    }

    /// `RRGGBB` or `#RRGGBB`; anything else (the empty default included) means the system accent colour.
    static func parseHex(_ string: String) -> RGB? {
        let digits = string.hasPrefix("#") ? String(string.dropFirst()) : string
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        return RGB(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }

    static func hex(_ rgb: RGB) -> String {
        let channel = { (value: Double) in Int((min(max(value, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", channel(rgb.red), channel(rgb.green), channel(rgb.blue))
    }

    /// The Titles style draws one point thinner, as it always has (3 → 2), but a visible border never drops to 0.
    func effectiveBorderWidth(titlesStyle: Bool) -> Double {
        guard titlesStyle, borderWidth > 0 else { return borderWidth }
        return max(borderWidth - 1, 1)
    }

    var hoveredFill: Double { fill / 2 }

    /// The halo is a shadow in the highlight colour: stronger glow, wider and more opaque.
    var glowRadius: Double { glow > 0 ? 4 + 20 * glow : 0 }
    var glowOpacity: Double { glow > 0 ? 0.45 + 0.55 * glow : 0 }

    func tileOpacity(isSelected: Bool) -> Double { isSelected ? 1 : 1 - dimOthers }

    private static func clamp(_ value: Int, _ low: Int, _ high: Int) -> Int { min(max(value, low), high) }
}
