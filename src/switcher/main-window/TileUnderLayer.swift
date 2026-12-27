import Cocoa

class TileUnderLayer: CALayer {
    let focusedLayer = noAnimation { CALayer() }
    let hoveredLayer = noAnimation { CALayer() }
    /// The Glass option: a sheen over the selected window's highlight, brighter at the top, plus a light inner rim.
    private let glassLayer = noAnimation { CAGradientLayer() }
    private let glassRimLayer = noAnimation { CALayer() }

    override init() {
        super.init()
        delegate = NoAnimationDelegate.shared
        for highlightLayer in [focusedLayer, hoveredLayer] {
            highlightLayer.isHidden = true
            addSublayer(highlightLayer)
        }
        glassLayer.colors = [NSColor(white: 1, alpha: 0.38).cgColor, NSColor(white: 1, alpha: 0.10).cgColor,
                             NSColor(white: 1, alpha: 0.02).cgColor, NSColor(white: 1, alpha: 0.12).cgColor]
        glassLayer.locations = [0, 0.45, 0.55, 1]
        // Layer y grows upward here, so (0.5, 1) is the top edge.
        glassLayer.startPoint = CGPoint(x: 0.5, y: 1)
        glassLayer.endPoint = CGPoint(x: 0.5, y: 0)
        glassRimLayer.borderColor = NSColor(white: 1, alpha: 0.45).cgColor
        glassRimLayer.borderWidth = 1
        for layer in [glassLayer, glassRimLayer] {
            layer.isHidden = true
            focusedLayer.addSublayer(layer)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    /// Where the focused highlight is on screen right now (mid-slide included), or nil when it is hidden.
    var focusedOnScreenFrame: CGRect? {
        focusedLayer.isHidden ? nil : (focusedLayer.presentation() ?? focusedLayer).frame
    }

    /// A `slideDuration` slides the focused highlight from where it is on screen, so each move of a held key
    /// starts from the previous slide's current position.
    func updateHighlight(focusedView: TileView?, hoveredView: TileView?, slideDuration: TimeInterval? = nil) {
        let from = slideDuration != nil ? focusedOnScreenFrame : nil
        updateLayer(focusedLayer, for: focusedView, isFocused: true)
        if let from, let slideDuration, !focusedLayer.isHidden, from != focusedLayer.frame {
            slide(focusedLayer, from: from, duration: slideDuration)
        }
        updateLayer(hoveredLayer, for: hoveredView, isFocused: false)
    }

    /// The layers carry no implicit actions (`noAnimation`), so the slide is an explicit animation from the old
    /// on-screen frame to the model frame `updateLayer` just set. The glass sublayers fill the highlight, so they
    /// resize along with it.
    private func slide(_ layer: CALayer, from: CGRect, duration: TimeInterval) {
        layer.add(Self.frameAnimation(position: CGPoint(x: from.midX, y: from.midY), size: from.size, duration: duration), forKey: "slide")
        for sublayer in [glassLayer, glassRimLayer] where !sublayer.isHidden {
            let inset = layer.bounds.width - sublayer.bounds.width
            let size = CGSize(width: max(from.width - inset, 0), height: max(from.height - inset, 0))
            sublayer.add(Self.frameAnimation(position: CGPoint(x: from.width / 2, y: from.height / 2), size: size, duration: duration), forKey: "slide")
        }
    }

    private static func frameAnimation(position: CGPoint, size: CGSize, duration: TimeInterval) -> CAAnimation {
        let positionAnimation = CABasicAnimation(keyPath: "position")
        positionAnimation.fromValue = NSValue(point: position)
        let boundsAnimation = CABasicAnimation(keyPath: "bounds")
        boundsAnimation.fromValue = NSValue(rect: CGRect(origin: .zero, size: size))
        let group = CAAnimationGroup()
        group.animations = [positionAnimation, boundsAnimation]
        group.duration = duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        return group
    }

    /// Draws the selected window's highlight at `rect` (also used by the Highlight… sheet's preview).
    func paintFocused(_ rect: CGRect, style: HighlightStyle, borderWidth: CGFloat, cornerRadius: CGFloat) {
        let color = Appearance.highlightColor(style)
        focusedLayer.frame = rect
        focusedLayer.cornerRadius = cornerRadius
        focusedLayer.backgroundColor = color.withAlphaComponent(style.fill).cgColor
        focusedLayer.borderColor = color.cgColor
        focusedLayer.borderWidth = borderWidth
        focusedLayer.shadowColor = color.cgColor
        focusedLayer.shadowOffset = .zero
        focusedLayer.shadowRadius = style.glowRadius
        focusedLayer.shadowOpacity = Float(style.glowOpacity)
        let bounds = CGRect(origin: .zero, size: rect.size)
        glassLayer.isHidden = !style.glass
        glassLayer.frame = bounds
        glassLayer.cornerRadius = cornerRadius
        let rimInset = borderWidth
        glassRimLayer.isHidden = !style.glass
        glassRimLayer.frame = bounds.insetBy(dx: rimInset, dy: rimInset)
        glassRimLayer.cornerRadius = max(cornerRadius - rimInset, 0)
        focusedLayer.isHidden = false
    }

    private func updateLayer(_ highlightLayer: CALayer, for view: TileView?, isFocused: Bool) {
        guard let view, view.frame != .zero else {
            highlightLayer.isHidden = true
            return
        }
        let hf = view.highlightFrame
        let rect = CGRect(
            x: view.frame.origin.x + hf.origin.x,
            y: view.frame.origin.y + hf.origin.y,
            width: hf.width,
            height: hf.height
        )
        if isFocused {
            paintFocused(rect, style: Preferences.highlightStyle, borderWidth: Appearance.highlightBorderWidth, cornerRadius: Appearance.cellCornerRadius)
            return
        }
        highlightLayer.frame = rect
        highlightLayer.cornerRadius = Appearance.cellCornerRadius
        highlightLayer.backgroundColor = Appearance.highlightHoveredBackgroundColor.cgColor
        highlightLayer.borderColor = Appearance.highlightHoveredBorderColor.cgColor
        highlightLayer.borderWidth = Appearance.highlightBorderWidth
        highlightLayer.isHidden = false
    }
}
