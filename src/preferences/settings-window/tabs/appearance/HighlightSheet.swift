import Cocoa

/// Settings › Appearance › Highlight…: how the selected window stands out in the switcher.
/// A live preview at the top redraws on every change with the same layer code the switcher uses.
class HighlightSheet: SheetWindow {
    private static let title = NSLocalizedString("Highlight", comment: "")
    private static let labelAccent = NSLocalizedString("Use the system accent color", comment: "")
    private static let labelColor = NSLocalizedString("Color", comment: "")
    private static let labelBorder = NSLocalizedString("Border thickness", comment: "")
    private static let labelFill = NSLocalizedString("Fill", comment: "")
    private static let labelGlow = NSLocalizedString("Glow", comment: "")
    private static let labelGlass = NSLocalizedString("Glass", comment: "")
    private static let labelDim = NSLocalizedString("Dim the other windows", comment: "")

    /// Pre-build search index for the open-button. See `SettingsSearchIndex.sheetSearchableStrings`.
    static let searchableStrings: [String] = [title, labelAccent, labelColor, labelBorder, labelFill, labelGlow, labelGlass, labelDim]

    private let preview = HighlightPreview()
    private var colorWell: NSColorWell!

    override func makeContentView() -> NSView {
        let table = TableGroupView(title: Self.title, width: SheetWindow.width)
        table.addRow(rightViews: [preview])
        colorWell = NSColorWell()
        colorWell.color = Appearance.color(HighlightStyle.parseHex(CachedUserDefaults.string("highlightColor")))
        colorWell.isEnabled = !Preferences.highlightUsesAccentColor
        colorWell.onAction = { [weak self] _ in self?.colorPicked() }
        table.addRow(leftText: Self.labelAccent, rightViews: LabelAndControl.makeSwitch("highlightUseAccentColor", extraAction: { [weak self] _ in
            self?.colorWell.isEnabled = !Preferences.highlightUsesAccentColor
            self?.preview.refresh()
        }))
        table.addRow(leftText: Self.labelColor, rightViews: [colorWell])
        addSlider(table, Self.labelBorder, "highlightBorderWidth", 0, Double(HighlightStyle.maxBorderWidth), "pt")
        addSlider(table, Self.labelFill, "highlightFill", 0, 100, "%")
        addSlider(table, Self.labelGlow, "highlightGlow", 0, 100, "%")
        table.addRow(leftText: Self.labelGlass, rightViews: LabelAndControl.makeSwitch("highlightGlass", extraAction: { [weak self] _ in self?.preview.refresh() }))
        addSlider(table, Self.labelDim, "highlightDimOthers", 0, Double(HighlightStyle.maxDimPercent), "%")
        preview.refresh()
        return table
    }

    private func addSlider(_ table: TableGroupView, _ label: String, _ rawName: String, _ min: Double, _ max: Double, _ unit: String) {
        let views = LabelAndControl.makeLabelWithSlider("", rawName, min, max, 0, false, unit, width: 180, extraAction: { [weak self] _ in
            self?.preview.refresh()
        })
        let indicator = views[2] as! NSTextField
        indicator.alignment = .right
        indicator.fit(56, indicator.fittingSize.height)
        table.addRow(leftText: label, rightViews: [views[1], indicator])
    }

    private func colorPicked() {
        guard let srgb = colorWell.color.usingColorSpace(.sRGB) else { return }
        Preferences.set("highlightColor", HighlightStyle.hex(HighlightStyle.RGB(red: Double(srgb.redComponent),
                                                                                  green: Double(srgb.greenComponent),
                                                                                  blue: Double(srgb.blueComponent))))
        preview.refresh()
    }
}

/// Three mock windows on a switcher-like dark backdrop; the middle one is selected and drawn by a real
/// `TileUnderLayer`, so the preview matches the switcher exactly.
private class HighlightPreview: NSView {
    private static let size = CGSize(width: 340, height: 120)
    private static let tileSize = CGSize(width: 90, height: 70)
    private let underLayer = TileUnderLayer()
    private var tiles = [CALayer]()

    init() {
        super.init(frame: CGRect(origin: .zero, size: Self.size))
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: Self.size.width).isActive = true
        heightAnchor.constraint(equalToConstant: Self.size.height).isActive = true
        wantsLayer = true
        layer!.backgroundColor = NSColor(white: 0.12, alpha: 1).cgColor
        layer!.cornerRadius = 14
        layer!.addSublayer(underLayer)
        underLayer.frame = bounds
        let gap = (Self.size.width - 3 * Self.tileSize.width) / 4
        for index in 0..<3 {
            let tile = CALayer()
            tile.frame = CGRect(x: gap + CGFloat(index) * (Self.tileSize.width + gap), y: (Self.size.height - Self.tileSize.height) / 2,
                                width: Self.tileSize.width, height: Self.tileSize.height).insetBy(dx: 8, dy: 8)
            tile.cornerRadius = 4
            tile.backgroundColor = NSColor(white: 0.55, alpha: 1).cgColor
            let titleBar = CALayer()
            titleBar.frame = CGRect(x: 0, y: tile.bounds.height - 10, width: tile.bounds.width, height: 10)
            titleBar.backgroundColor = NSColor(white: 0.75, alpha: 1).cgColor
            tile.addSublayer(titleBar)
            tile.masksToBounds = true
            tile.actions = ["opacity": NSNull()]
            layer!.addSublayer(tile)
            tiles.append(tile)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    func refresh() {
        let style = Preferences.highlightStyle
        let selected = tiles[1]
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        underLayer.paintFocused(selected.frame.insetBy(dx: -8, dy: -8), style: style,
                                borderWidth: CGFloat(style.borderWidth), cornerRadius: 10)
        for tile in tiles {
            tile.opacity = Float(style.tileOpacity(isSelected: tile === selected))
        }
        CATransaction.commit()
    }
}
