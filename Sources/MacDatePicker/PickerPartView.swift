import AppKit

/// The base of every view of the control: created in code only, with its origin at the top left.
/// It owns the enabled, dimmed and bezel state and the surface every part draws, and it draws text
/// through a cache of laid-out lines, so a redraw lays out no text again.
class PickerPartView: NSView {
    private struct LineKey: Hashable {
        let text: String
        let font: NSFont
    }

    private struct Line {
        let line: CTLine
        let width: CGFloat
        /// From the vertical centre of the text down to its baseline.
        let baselineOffset: CGFloat
    }

    /// The app's tint for the selection. `nil`, the default, is the system accent colour.
    var tint: NSColor? {
        didSet { if tint != oldValue { needsDisplay = true } }
    }

    /// The colour of the selection.
    var accent: NSColor { PickerStyle.Color.accent(tint) }

    /// Whether the person can use the view. A subclass adds what a change also stops.
    var isEnabled = true {
        didSet { updateDimming() }
    }

    /// Whether the view dims itself when disabled. A parent that dims the whole control turns it off.
    var dimsWhenDisabled = true {
        didSet { updateDimming() }
    }

    /// Whether the view draws its own surface and outline.
    var isBezeled = true {
        didSet { needsDisplay = true }
    }

    /// Whether the view draws for Increase Contrast, as its appearance says; a test sets
    /// `contrastOverride`, since an appearance made by its name is never the high-contrast one.
    var increasesContrast: Bool { contrastOverride ?? effectiveAppearance.isHighContrast }

    var contrastOverride: Bool? {
        didSet {
            updateDimming()
            needsDisplay = true
        }
    }

    /// Shift-Tab from a part never stops on a view that holds it. With Full Keyboard Access the
    /// control is a key view of its own, just before its parts, and gives the focus straight back
    /// to a part, which would keep the focus in the picker (#170).
    override var previousValidKeyView: NSView? {
        let previous = super.previousValidKeyView
        guard let previous, isDescendant(of: previous) else { return previous }
        return previous.previousValidKeyView
    }

    /// Where the view posts what changed for assistive technology. A test records the
    /// notifications instead.
    var notificationPoster: (_ element: NSView, _ notification: NSAccessibility.Notification) -> Void = {
        element, notification in
        NSAccessibility.post(element: element, notification: notification)
    }

    /// Tells assistive technology that something of the view changed (#59).
    func post(_ notification: NSAccessibility.Notification) {
        notificationPoster(self, notification)
    }

    /// Dims the whole view when it is disabled, more lightly under Increase Contrast.
    private func updateDimming() {
        let dimmed = !isEnabled && dimsWhenDisabled
        alphaValue =
            dimmed ? PickerStyle.Opacity.disabled(highContrast: increasesContrast) : PickerStyle.Opacity.enabled
    }

    /// A drawn symbol: its name, its configuration and its colour, so another colour or size of the
    /// same symbol is never drawn from the first image (#49).
    private struct SymbolKey: Hashable {
        let name: String
        let configuration: NSImage.SymbolConfiguration
        let color: NSColor
    }

    private var lines: [LineKey: Line] = [:]
    private var symbols: [SymbolKey: NSImage] = [:]

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The views of MacDatePicker are created in code")
    }

    override var isFlipped: Bool { true }

    // MARK: Key window

    /// Whether the view draws something else in a window that is not key. A subclass that does
    /// turns it on, and is drawn again when its window becomes the key window or stops being it.
    var followsKeyWindow: Bool { false }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard followsKeyWindow else { return }
        let center = NotificationCenter.default
        let changes = [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification]
        for change in changes { center.removeObserver(self, name: change, object: nil) }
        guard let window else { return }
        for change in changes {
            center.addObserver(self, selector: #selector(windowKeyChanged(_:)), name: change, object: window)
        }
    }

    @objc private func windowKeyChanged(_ notification: Notification) {
        needsDisplay = true
    }

    // MARK: Surface

    /// The view's bounds, inset so that a hairline outline sits on whole pixels.
    var outlineRect: CGRect {
        bounds.insetBy(dx: PickerStyle.Stroke.outlineInset, dy: PickerStyle.Stroke.outlineInset)
    }

    /// The shape of the view's surface: its outline rectangle with corners of a radius.
    func surfacePath(cornerRadius radius: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: outlineRect, xRadius: radius, yRadius: radius)
    }

    /// Fills a shape as the control surface and outlines it with a hairline.
    func drawSurface(_ path: NSBezierPath) {
        PickerStyle.Color.surface.setFill()
        path.fill()
        strokeOutline(path)
    }

    /// Outlines a shape with the hairline of a surface.
    func strokeOutline(_ path: NSBezierPath, color: NSColor = PickerStyle.Color.outline) {
        color.setStroke()
        path.lineWidth = PickerStyle.Stroke.outline
        path.stroke()
    }

    /// Forgets the laid-out text and symbols. A view calls it when its words or digits change.
    func forgetDrawnText() {
        lines.removeAll(keepingCapacity: true)
        symbols.removeAll(keepingCapacity: true)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        // A dimmed view takes the disabled opacity of its new appearance.
        updateDimming()
        forgetDrawnText()
        needsDisplay = true
    }

    private func line(for text: String, font: NSFont) -> Line {
        let key = LineKey(text: text, font: font)
        if let line = lines[key] { return line }
        // The colour comes from the context, so one line serves every state of a day.
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
        ]
        let laidOut = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(laidOut, &ascent, &descent, nil)
        let line = Line(line: laidOut, width: width, baselineOffset: (ascent - descent) / 2)
        lines[key] = line
        return line
    }

    /// How far from the start of a laid-out text the character at a UTF-16 offset stands, in the
    /// order the line shows it, so a right-to-left text gives its own places.
    func offset(ofUTF16 index: Int, in text: String, font: NSFont) -> CGFloat {
        CTLineGetOffsetForStringIndex(line(for: text, font: font).line, index, nil)
    }

    /// The width of a text in a font, from the cache.
    func width(of text: String, font: NSFont) -> CGFloat {
        line(for: text, font: font).width
    }

    /// Draws one line of text with its centre at a point.
    func draw(_ text: String, font: NSFont, color: NSColor, centeredAt center: CGPoint) {
        let line = line(for: text, font: font)
        draw(line, color: color, at: CGPoint(x: center.x - line.width / 2, y: center.y + line.baselineOffset))
    }

    /// Draws one line of text that starts at `x`, centred vertically on `centerY`.
    func draw(_ text: String, font: NSFont, color: NSColor, startingAt x: CGFloat, centerY: CGFloat) {
        let line = line(for: text, font: font)
        draw(line, color: color, at: CGPoint(x: x, y: centerY + line.baselineOffset))
    }

    /// Draws one line of text that starts at `x`, on a baseline.
    func draw(_ text: String, font: NSFont, color: NSColor, startingAt x: CGFloat, baseline: CGFloat) {
        draw(line(for: text, font: font), color: color, at: CGPoint(x: x, y: baseline))
    }

    private func draw(_ line: Line, color: NSColor, at baseline: CGPoint) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        color.setFill()
        // The view is flipped and Core Text is not, so the text is mirrored back.
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = baseline
        CTLineDraw(line.line, context)
    }

    /// Draws a system symbol with its centre at a point, in the colour given. The symbol is a mask
    /// filled with the colour, as a text is, so it shows the colour's own value: a palette colour
    /// drew a translucent colour such as `secondaryLabelColor` about twice as pale (#49).
    func draw(
        symbol name: String, configuration: NSImage.SymbolConfiguration = PickerStyle.Font.glyph, color: NSColor,
        centeredAt center: CGPoint
    ) {
        let key = SymbolKey(name: name, configuration: configuration, color: color)
        let image: NSImage
        if let kept = symbols[key] {
            image = kept
        } else {
            guard
                let mask = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                    .withSymbolConfiguration(configuration)
            else { return }
            let made = NSImage(size: mask.size, flipped: false) { rect in
                mask.draw(in: rect)
                color.setFill()
                rect.fill(using: .sourceIn)
                return true
            }
            symbols[key] = made
            image = made
        }
        let size = image.size
        let target = CGRect(
            x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
        // The image already holds the colour, applied once (#49); filling it again here, as the
        // merge of #40 and #49 did, applied a translucent colour's alpha twice.
        image.draw(
            in: target, from: .zero, operation: .sourceOver, fraction: PickerStyle.Opacity.enabled,
            respectFlipped: true, hints: nil)
    }
}

/// A part of a view as assistive technology sees it: a day, an arrow, a segment or a hand. It is
/// enabled while its view is enabled and its own rule allows it, read when asked, so a later change
/// of the view's `isEnabled` reaches an element that was read before, with no rebuild (#167).
///
/// AppKit declares the element outside the main actor and calls it on the main thread.
nonisolated class PickerPartElement: NSAccessibilityElement {
    /// Whether the part's own rule allows it, such as a day that can be chosen.
    nonisolated(unsafe) var isAllowed = true

    override func isAccessibilityEnabled() -> Bool {
        guard isAllowed else { return false }
        nonisolated(unsafe) let view = accessibilityParent()
        return MainActor.assumeIsolated { (view as? PickerPartView)?.isEnabled ?? false }
    }
}
