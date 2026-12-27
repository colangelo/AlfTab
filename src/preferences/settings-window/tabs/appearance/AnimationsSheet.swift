import Cocoa

class AnimationsSheet: SheetWindow {
    private static let title = NSLocalizedString("Animations", comment: "")
    private static let labelDelay = NSLocalizedString("Apparition delay of Switcher", comment: "")
    private static let labelFadeOut = NSLocalizedString("Fade out animation of Switcher", comment: "")
    private static let labelFadeIn = NSLocalizedString("Fade in animation of Preview", comment: "")
    private static let labelSmoothMove = NSLocalizedString("Smooth selection movement", comment: "")
    private static let labelStep = NSLocalizedString("Duration of a one-step move", comment: "")
    private static let labelFullView = NSLocalizedString("Duration of a full-screen move", comment: "")

    /// Pre-build search index for the open-button. See `SettingsSearchIndex.sheetSearchableStrings`.
    static let searchableStrings: [String] = [title, labelDelay, labelFadeOut, labelFadeIn, labelSmoothMove, labelStep, labelFullView]

    override func makeContentView() -> NSView {
        let table = TableGroupView(title: Self.title, width: SheetWindow.width)
        addSlider(table, Self.labelDelay, "windowDisplayDelay", 0, 900, ticks: 19)
        table.addRow(leftText: Self.labelFadeOut, rightViews: LabelAndControl.makeSwitch("fadeOutAnimation"))
        table.addRow(leftText: Self.labelFadeIn, rightViews: LabelAndControl.makeSwitch("previewFadeInAnimation"))
        // The keyboard selection's scroll and highlight slide; macOS Reduce Motion turns it off too.
        table.addRow(leftText: Self.labelSmoothMove, rightViews: LabelAndControl.makeSwitch("smoothSelectionMove", extraAction: { [weak self] _ in
            self?.syncSmoothMoveSliders()
        }))
        smoothMoveSliders = [
            addSlider(table, Self.labelStep, "smoothMoveStepMs", SmoothMoveTiming.stepRangeMs, ticks: 11),
            addSlider(table, Self.labelFullView, "smoothMoveFullViewMs", SmoothMoveTiming.fullViewRangeMs, ticks: 14),
        ]
        syncSmoothMoveSliders()
        return table
    }

    private var smoothMoveSliders = [NSControl]()

    private func syncSmoothMoveSliders() {
        smoothMoveSliders.forEach { $0.isEnabled = Preferences.smoothSelectionMove }
    }

    @discardableResult
    private func addSlider(_ table: TableGroupView, _ label: String, _ rawName: String, _ range: ClosedRange<Int>, ticks: Int) -> NSControl {
        addSlider(table, label, rawName, Double(range.lowerBound), Double(range.upperBound), ticks: ticks)
    }

    @discardableResult
    private func addSlider(_ table: TableGroupView, _ label: String, _ rawName: String, _ min: Double, _ max: Double, ticks: Int) -> NSControl {
        let views = LabelAndControl.makeLabelWithSlider("", rawName, min, max, ticks, true, "ms", width: 180)
        let indicator = views[2] as! NSTextField
        indicator.alignment = .right
        indicator.fit(56, indicator.fittingSize.height)
        table.addRow(leftText: label, rightViews: [views[1], indicator])
        return views[1] as! NSControl
    }
}
