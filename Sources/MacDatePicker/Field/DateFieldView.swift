import AppKit
import MacDatePickerKit

typealias DateFieldPart = DateFieldSegments.Field
typealias DateFieldStep = DateFieldSegments.Step

/// The editable field of the text styles: one segment per part of the date, in the locale's
/// order, with the keys of the native `NSDatePicker` field.
///
/// The view changes nothing itself: it tells its owner the date a key gives, and the owner sets
/// the model, after its limits and its delegate.
final class DateFieldView: PickerPartView {
    /// What the view shows. Setting it redraws the field.
    struct Model: Equatable {
        var date: Date
        var elements: DatePickerElements
        var allowed: ClosedRange<Date>?
        /// The calendar, with its time zone.
        var calendar: Calendar
        var locale: Locale
        /// The minutes a step of the minute segment stops at: an extension, every minute by default.
        var minuteInterval = MinuteInterval.standard
        /// How the field writes the date where the app chose something else than the native
        /// layout: an opt-in, the default layout otherwise.
        var format = DateFieldFormat.native
        /// Whether the field holds no date and shows a placeholder in each segment. `date` is
        /// then the date a step or a typed value starts from.
        var isEmpty = false
        /// Whether the person can clear the date: an opt-in, off by default.
        var canBeEmpty = false
    }

    /// How the field is framed and coloured, with the meaning of the native properties.
    struct Look: Equatable {
        var isBezeled = true
        var isBordered = false
        var drawsBackground = false
        var backgroundColor = PickerStyle.Color.surface
        var textColor = PickerStyle.Color.controlText
    }

    /// One run of the field where it is drawn.
    private enum ShapePart: Equatable {
        case part(DateFieldPart)
        case text(String)
    }

    var look = Look() {
        didSet {
            guard look != oldValue else { return }
            if look.isBezeled != oldValue.isBezeled { frameChanged() }
            needsDisplay = true
        }
    }

    /// The control size, which sets the corners of the box.
    var controlSize: NSControl.ControlSize = .regular {
        didSet { if controlSize != oldValue { frameChanged() } }
    }

    /// The font of the text. Its size sets the size of the field, as natively.
    var font = PickerStyle.Font.field {
        didSet { if font != oldValue { measure() } }
    }

    override var isEnabled: Bool {
        didSet { if !isEnabled { endTyping() } }
    }

    /// Called with the value a key, a typed value, a step or a pasted text gives: a date or a
    /// length of time, as the source holds. The owner sets the source.
    var onChange: ((FieldValue) -> Void)?
    /// Called when the person clears the date. The owner sets the model.
    var onClear: (() -> Void)?
    /// Called for Escape. `false` when the owner has nothing to close: the key then goes to the
    /// next responder, as natively.
    var onCancel: (() -> Bool)?
    /// Called when another segment is selected, on a press, and when focus arrives or leaves.
    var onSelectionChange: (() -> Void)?
    /// Whether Copy, Paste and Cut work in the field. On by default: they do nothing until the
    /// person asks for them.
    var allowsPasteboard = true
    /// Where Copy writes and Paste reads. A test gives a pasteboard of its own.
    var pasteboard = NSPasteboard.general
    /// Tells the person that a pasted text is no date. A test counts the calls.
    var refuse: () -> Void = { NSSound.beep() }
    /// Runs the delay after which a typed digit becomes final.
    var scheduler = PickerScheduler.timer
    /// Whether the selected segment is marked while the window is not the key window. The native
    /// field marks it only in the key window.
    var marksSelectionWithoutKeyWindow = false {
        didSet { needsDisplay = true }
    }

    /// The rule the field shows, which the owner gives: a date or a length of time. The view
    /// reads its segments and its keys through it alone. The owner sets it only when it changed,
    /// as a new source ends the typing.
    var source: any FieldSource {
        didSet { reload() }
    }
    /// The digits typed into the selected segment that are not final yet.
    var entry: FieldEntry? {
        didSet {
            needsDisplay = true
            accessibilityIsStale = true
        }
    }
    /// Whether the selected segment holds a complete typed value and takes no digit until the
    /// delay ends or the selection moves, as natively.
    var isTypingLocked = false
    var cancelDelay: PickerScheduler.Cancel?
    var accessibilityIsStale = true

    private var storedSelection: DateFieldPart?
    private var shape: [ShapePart] = []
    private var widths: [DateFieldPart: CGFloat] = [:]
    /// The segments' indexes from left to right as drawn.
    private var drawnOrder: [Int] = []
    /// For each segment, whether its text ends at the right edge of its rectangle.
    private var endsAtRightEdge: [Bool] = []
    private var contentWidth: CGFloat = 0

    init(source: any FieldSource) {
        self.source = source
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        measure()
        setFrameSize(intrinsicContentSize)
    }

    /// The selected segment: the one selected before, whatever the focus, and the first in
    /// reading order until another is selected.
    var selectedPart: DateFieldPart? {
        let parts = source.parts
        if let storedSelection, parts.contains(storedSelection) { return storedSelection }
        return parts.first
    }

    /// Whether the view is its window's first responder.
    private(set) var isFocused = false

    var marksSelection: Bool {
        isFocused && (marksSelectionWithoutKeyWindow || window?.isKeyWindow == true)
    }

    private var currentShape: [ShapePart] {
        source.segments.map { segment in segment.field.map { .part($0) } ?? .text(segment.text) }
    }

    // MARK: Model

    private func reload() {
        // A date set from outside ends the typing: the digits belonged to the date before.
        if entry != nil { endTyping() }
        if currentShape != shape { measure() }
        needsDisplay = true
        accessibilityIsStale = true
    }

    /// Gives each segment the width of its widest text, so the field has one size for every date.
    private func measure() {
        shape = currentShape
        widths = [:]
        for part in source.parts {
            let texts = source.possibleTexts(of: part).union([source.placeholder(of: part)])
            widths[part] = texts.map { width(of: $0, font: font) }.max()
        }
        let segments = source.segments
        contentWidth = segments.reduce(0) { $0 + width(of: $1) }
        drawnOrder = source.isRightToLeft ? Self.drawnOrder(of: segments, font: font) : Array(segments.indices)
        endsAtRightEdge = Self.sides(of: drawnOrder, fields: segments.map(\.field), isRightToLeft: source.isRightToLeft)
        // The lines of every possible text are not needed again.
        forgetDrawnText()
        invalidateIntrinsicContentSize()
        noteFocusRingMaskChanged()
        needsDisplay = true
        accessibilityIsStale = true
    }

    private func width(of segment: DateFieldSegments.Segment) -> CGFloat {
        segment.field.flatMap { widths[$0] } ?? width(of: segment.text, font: font)
    }

    /// Whether the text of a segment ends at the right edge of its rectangle or starts at the left.
    func textEndsAtRightEdge(at index: Int) -> Bool { endsAtRightEdge[index] }

    /// The side each segment's text is drawn at. A segment is as wide as its widest text, so a
    /// shorter text leaves room: the text stays beside the segment that follows it in reading
    /// order, wherever the line draws that one, and the last segment stays beside the one before
    /// it. So the text and the separator after it read as the formatter writes them. The era
    /// starts at the leading edge of its room, as on the native field
    /// ([#42](https://github.com/martonpaulo/MacDatePicker/issues/42)), and a day period that
    /// ends a left-to-right line ends at the right edge of its room, as there
    /// ([#145](https://github.com/martonpaulo/MacDatePicker/issues/145)).
    private static func sides(of drawnOrder: [Int], fields: [DateFieldPart?], isRightToLeft: Bool) -> [Bool] {
        var places = [Int](repeating: 0, count: drawnOrder.count)
        for (place, index) in drawnOrder.enumerated() { places[index] = place }
        return places.indices.map { index in
            if fields[index] == .era { return isRightToLeft }
            if fields[index] == .dayPeriod, index == places.count - 1, !isRightToLeft { return true }
            let neighbour = index + 1 < places.count ? index + 1 : index - 1
            // A segment alone starts at the leading edge.
            guard places.indices.contains(neighbour) else { return isRightToLeft }
            return places[neighbour] > places[index]
        }
    }

    /// The order a right-to-left line draws the segments in, from left to right. The line keeps
    /// each number left to right, so the order is not the reading order reversed; Core Text lays
    /// the whole text out once and each segment is placed where its first glyph falls.
    private static func drawnOrder(of segments: [DateFieldSegments.Segment], font: NSFont) -> [Int] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.baseWritingDirection = .rightToLeft
        let text = segments.map(\.text).joined()
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: text, attributes: [.font: font, .paragraphStyle: paragraph]))
        var ends: [Int] = []
        for segment in segments { ends.append((ends.last ?? 0) + segment.text.utf16.count) }
        var leftEdges = [CGFloat](repeating: .greatestFiniteMagnitude, count: ends.count)
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(run)
            var indexes = [CFIndex](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetStringIndices(run, CFRange(), &indexes)
            CTRunGetPositions(run, CFRange(), &positions)
            for (index, position) in zip(indexes, positions) {
                guard let segment = ends.firstIndex(where: { index < $0 }) else { continue }
                leftEdges[segment] = min(leftEdges[segment], position.x)
            }
        }
        return leftEdges.indices.sorted { leftEdges[$0] < leftEdges[$1] }
    }

    // MARK: Geometry

    override var intrinsicContentSize: NSSize {
        let inset = textInset
        // Up to a whole pixel, as the native field: half a point on a screen of two pixels a point.
        let scale = backingScale
        let width = ((contentWidth + inset.width * 2) * scale).rounded(.up) / scale
        return CGSize(width: width, height: FieldMetrics.lineHeight(of: font) + inset.height * 2)
    }

    /// The rectangle of each segment, in the order of the segments. The text is pinned to the
    /// leading edge of the locale and centred vertically.
    ///
    /// The line stands on a whole pixel, as in the native text field. From left to right each
    /// rectangle keeps its own place, as the glyphs of one laid-out text do: put on whole pixels,
    /// a separator touched the number before it
    /// ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).
    func segmentRects() -> [CGRect] {
        let top = lineTop(in: bounds.height)
        return unalignedSegmentRects().map { CGRect(x: $0.minX, y: top, width: $0.width, height: $0.height) }
    }

    /// The top of the line of text in a height, on a whole pixel.
    private func lineTop(in height: CGFloat) -> CGFloat {
        let scale = backingScale
        return ((height - FieldMetrics.lineHeight(of: font)) / 2 * scale).rounded(.up) / scale
    }

    /// From the top of the view, at its own height, to the baseline of its text.
    var baselineOffset: CGFloat { lineTop(in: intrinsicContentSize.height) + font.ascender.rounded(.up) }

    /// The rectangle of each segment, its top not yet on a whole pixel: one after the other, each
    /// as wide as its widest text, in the middle of the field's height.
    private func unalignedSegmentRects() -> [CGRect] {
        let height = FieldMetrics.lineHeight(of: font)
        let segments = source.segments
        let inset = textInset.width
        var x = source.isRightToLeft ? bounds.maxX - inset - contentWidth : inset
        var rects = [CGRect](repeating: .zero, count: segments.count)
        for index in drawnOrder {
            let width = width(of: segments[index])
            rects[index] = CGRect(x: x, y: (bounds.height - height) / 2, width: width, height: height)
            x += width
        }
        return rects
    }

    /// The rectangle of the mark behind a selected part, as the native field draws it: the part's
    /// place before it is put on pixels, a point wider on each side, each edge on the nearest
    /// pixel. The native field counts its rows from the bottom, so a mark half way between two
    /// rows of pixels goes up: on a screen of one pixel a point it can start a point above its
    /// text ([#145](https://github.com/martonpaulo/MacDatePicker/issues/145)).
    func markRect(of part: DateFieldPart) -> CGRect? {
        guard let index = source.segments.firstIndex(where: { $0.field == part }) else { return nil }
        let scale = backingScale
        let rect = unalignedSegmentRects()[index].insetBy(dx: -FieldMetrics.segmentMarkOutset, dy: 0)
        let minX = (rect.minX * scale).rounded(.toNearestOrAwayFromZero) / scale
        let maxX = (rect.maxX * scale).rounded(.toNearestOrAwayFromZero) / scale
        let fromBottom = ((bounds.height - rect.maxY) * scale).rounded(.toNearestOrAwayFromZero) / scale
        return CGRect(x: minX, y: bounds.height - fromBottom - rect.height, width: maxX - minX, height: rect.height)
    }

    /// The pixels in a point of the screen the field is drawn for.
    private var backingScale: CGFloat {
        window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 1
    }

    /// The editable segments from left to right as drawn, which the arrow keys follow.
    var drawnParts: [DateFieldPart] {
        let segments = source.segments
        return drawnOrder.compactMap { segments[$0].field }
    }

    func rect(of part: DateFieldPart) -> CGRect? {
        source.segments.firstIndex { $0.field == part }.map { segmentRects()[$0] }
    }

    /// The editable segment under a point, or the nearest one beside it: a press on the fixed
    /// text or past the last segment still selects a segment.
    func part(at point: CGPoint) -> DateFieldPart? {
        let rects = segmentRects()
        let segments = source.segments
        let editable = segments.indices.filter { segments[$0].field != nil }
        let nearest = editable.min { first, second in
            Self.distance(from: point.x, to: rects[first]) < Self.distance(from: point.x, to: rects[second])
        }
        return nearest.flatMap { segments[$0].field }
    }

    private static func distance(from x: CGFloat, to rect: CGRect) -> CGFloat {
        max(rect.minX - x, x - rect.maxX, 0)
    }

    // MARK: Selection and focus

    func select(_ part: DateFieldPart?) {
        guard let part, part != selectedPart else { return }
        commitEntry()
        storedSelection = part
        // A move away lets the segment take digits again.
        endTyping()
        needsDisplay = true
        accessibilityIsStale = true
        post(.selectedChildrenChanged)
        onSelectionChange?()
    }

    override var acceptsFirstResponder: Bool { isEnabled }
    override var needsPanelToBecomeKey: Bool { true }

    override func becomeFirstResponder() -> Bool {
        isFocused = true
        needsDisplay = true
        onSelectionChange?()
        return true
    }

    override func resignFirstResponder() -> Bool {
        commitEntry()
        endTyping()
        isFocused = false
        needsDisplay = true
        onSelectionChange?()
        return true
    }

    /// The width is whole pixels of the screen, so a screen of another scale changes it (#95).
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        invalidateIntrinsicContentSize()
        superview?.invalidateIntrinsicContentSize()
        superview?.needsLayout = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // AppKit gives the focus to the window when the focused view leaves it, and does not
        // ask the view to resign.
        if isFocused, window?.firstResponder !== self { _ = resignFirstResponder() }
    }

    /// The selected segment is marked only in a key window.
    override var followsKeyWindow: Bool { true }

    // MARK: Frame and focus ring

    /// How far the box draws its outline outside the part a layout lines up.
    var outline: CGFloat { FieldMetrics.outline(isBezeled: look.isBezeled) }

    private var textInset: CGSize { FieldMetrics.textInset(isBezeled: look.isBezeled) }

    private func frameChanged() {
        invalidateIntrinsicContentSize()
        noteFocusRingMaskChanged()
        needsDisplay = true
    }

    /// The outline's own path, half its width inside the edge of the view.
    var outlinePath: NSBezierPath {
        surfacePath(cornerRadius: PickerStyle.Radius.field(for: controlSize) + PickerStyle.Stroke.outlineInset)
    }

    /// The box without its outline: the part a layout lines up and the focus ring goes around.
    private var box: CGRect { bounds.insetBy(dx: outline, dy: outline) }

    var boxPath: NSBezierPath {
        let radius = PickerStyle.Radius.field(for: controlSize)
        return NSBezierPath(roundedRect: box, xRadius: radius, yRadius: radius)
    }

    /// The system's ring goes around the box without its outline, as around a native text field,
    /// and the system animates it. A field with no bezel has no ring: the marked segment alone
    /// shows its focus, as in the native date picker (#188).
    override var focusRingMaskBounds: NSRect { look.isBezeled ? box : .zero }

    override func drawFocusRingMask() {
        boxPath.fill()
    }
}
