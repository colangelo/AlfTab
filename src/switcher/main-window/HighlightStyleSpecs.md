# HighlightStyle specs

`HighlightStyle` turns the Settings › Appearance › Highlight… preferences into the values the selected-window
highlight draws (`TileUnderLayer`), the dimming of the other windows (`TilesView.presentSelection`) and the sheet's
preview. Fork feature. Tests: `HighlightStyleTests.swift`.

### A. The stored defaults reproduce the original look
System accent colour, 3 pt border, 20% fill, no glow, no glass, no dimming.
- **testStoredDefaultsAreTheOriginalLook**

### B. Out-of-range stored values are clamped
Border 0–10 pt, fill and glow 0–100%, dimming 0–80% (a fully faded window would vanish).
- **testValuesAreClampedToTheirRanges**

### C. Colour
Stored as `#RRGGBB` (the `#` is optional); empty or malformed means the system accent colour.
- **testHexParsesWithOrWithoutHash**
- **testEmptyOrMalformedColourMeansSystemAccent**
- **testHexRoundTrips**

### D. The Titles style draws one point thinner
As before (3 → 2), but a chosen border never disappears (1 stays 1; 0 stays 0).
- **testTitlesStyleBorderIsOnePointThinner**
- **testTitlesStyleKeepsAOnePointBorderVisible**

### E. Glow
A shadow in the highlight colour; 0 draws none, and a stronger glow is wider and more opaque, never above 1.
- **testNoGlowDrawsNoHalo**
- **testStrongerGlowIsWiderAndMoreOpaque**

### F. Dimming the other windows
Only the unselected windows fade; the selected one stays fully opaque.
- **testDimmingFadesOnlyTheOtherWindows**
