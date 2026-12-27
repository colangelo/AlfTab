import XCTest

/// Spec: HighlightStyleSpecs.md. Groups: A defaults · B stored values are clamped · C colour · D border in the
/// Titles style · E glow · F dimming the other windows.
final class HighlightStyleTests: XCTestCase {

    private static func style(color: String = "", border: Int = 3, fill: Int = 20, glow: Int = 0, glass: Bool = false, dim: Int = 0) -> HighlightStyle {
        HighlightStyle.from(color: color, borderWidth: border, fillPercent: fill, glowPercent: glow, glass: glass, dimPercent: dim)
    }

    // MARK: - A. The stored defaults reproduce the original look

    func testStoredDefaultsAreTheOriginalLook() {
        XCTAssertEqual(Self.style(), HighlightStyle.defaults)
    }

    // MARK: - B. Out-of-range stored values are clamped

    func testValuesAreClampedToTheirRanges() {
        let high = Self.style(border: 99, fill: 150, glow: 300, dim: 100)
        XCTAssertEqual(high.borderWidth, Double(HighlightStyle.maxBorderWidth))
        XCTAssertEqual(high.fill, 1)
        XCTAssertEqual(high.glow, 1)
        XCTAssertEqual(high.dimOthers, Double(HighlightStyle.maxDimPercent) / 100)
        let low = Self.style(border: -4, fill: -1, glow: -1, dim: -1)
        XCTAssertEqual(low.borderWidth, 0)
        XCTAssertEqual(low.fill, 0)
        XCTAssertEqual(low.glow, 0)
        XCTAssertEqual(low.dimOthers, 0)
    }

    // MARK: - C. Colour: empty or malformed means the system accent colour

    func testHexParsesWithOrWithoutHash() {
        let orange = HighlightStyle.RGB(red: 1, green: 128.0 / 255, blue: 0)
        XCTAssertEqual(HighlightStyle.parseHex("#FF8000"), orange)
        XCTAssertEqual(HighlightStyle.parseHex("ff8000"), orange)
    }

    func testEmptyOrMalformedColourMeansSystemAccent() {
        for stored in ["", "#FFF", "#GGGGGG", "#FF80001", "accent"] {
            XCTAssertNil(HighlightStyle.parseHex(stored), stored)
        }
    }

    func testHexRoundTrips() {
        let rgb = HighlightStyle.RGB(red: 0.2, green: 0.6, blue: 1)
        let stored = HighlightStyle.hex(rgb)
        XCTAssertEqual(stored, "#3399FF")
        XCTAssertEqual(HighlightStyle.parseHex(stored), rgb)
    }

    // MARK: - D. The Titles style draws one point thinner, never invisible

    func testTitlesStyleBorderIsOnePointThinner() {
        XCTAssertEqual(HighlightStyle.defaults.effectiveBorderWidth(titlesStyle: true), 2)
        XCTAssertEqual(HighlightStyle.defaults.effectiveBorderWidth(titlesStyle: false), 3)
    }

    func testTitlesStyleKeepsAOnePointBorderVisible() {
        XCTAssertEqual(Self.style(border: 1).effectiveBorderWidth(titlesStyle: true), 1)
        XCTAssertEqual(Self.style(border: 0).effectiveBorderWidth(titlesStyle: true), 0)
    }

    // MARK: - E. Glow

    func testNoGlowDrawsNoHalo() {
        XCTAssertEqual(HighlightStyle.defaults.glowRadius, 0)
        XCTAssertEqual(HighlightStyle.defaults.glowOpacity, 0)
    }

    func testStrongerGlowIsWiderAndMoreOpaque() {
        let soft = Self.style(glow: 25)
        let strong = Self.style(glow: 100)
        XCTAssertGreaterThan(strong.glowRadius, soft.glowRadius)
        XCTAssertGreaterThan(strong.glowOpacity, soft.glowOpacity)
        XCTAssertLessThanOrEqual(strong.glowOpacity, 1)
    }

    // MARK: - F. Dimming the other windows

    func testDimmingFadesOnlyTheOtherWindows() {
        let dimmed = Self.style(dim: 40)
        XCTAssertEqual(dimmed.tileOpacity(isSelected: true), 1)
        XCTAssertEqual(dimmed.tileOpacity(isSelected: false), 0.6, accuracy: 1e-9)
        XCTAssertEqual(HighlightStyle.defaults.tileOpacity(isSelected: false), 1)
    }
}
