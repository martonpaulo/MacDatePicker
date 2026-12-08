import AppKit
import Testing

@testable import MacDatePicker

/// The colour of the selection: the system accent colour, as natively, or the tint the app gives.
@Suite struct TintTests {
    private typealias Harness = FieldHarness

    private static let tint = NSColor(srgbRed: 0.8, green: 0.1, blue: 0.6, alpha: 1)

    private static func graphical() -> Harness {
        let harness = Harness()
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        return harness
    }

    /// The colour drawn at the edge of the selected day's circle, where no digit lies.
    private static func selectionColor(of month: MonthView) throws -> NSColor {
        let bitmap = try #require(month.bitmapImageRepForCachingDisplay(in: month.bounds))
        month.cacheDisplay(in: month.bounds, to: bitmap)
        let mark = month.markRect(at: try #require(month.focusedIndex))
        let scale = CGFloat(bitmap.pixelsWide) / month.bounds.width
        let point = CGPoint(x: (mark.minX + 3) * scale, y: mark.midY * scale)
        return try #require(bitmap.colorAt(x: Int(point.x), y: Int(point.y))?.usingColorSpace(.sRGB))
    }

    private static func isNear(_ color: NSColor, _ other: NSColor) -> Bool {
        guard let other = other.usingColorSpace(.sRGB) else { return false }
        // The picture is kept in the display's colour space, so a component moves a little.
        return abs(color.redComponent - other.redComponent) < 0.1
            && abs(color.greenComponent - other.greenComponent) < 0.1
            && abs(color.blueComponent - other.blueComponent) < 0.1
    }

    @Test func withoutATintTheSelectionIsTheAccentColour() throws {
        let harness = Self.graphical()
        let month = harness.control.graphical.monthView
        month.appearance = NSAppearance(named: .aqua)

        #expect(harness.control.tintColor == nil)
        #expect(month.tint == nil && harness.field.tint == nil)
        var accent = NSColor.clear
        month.effectiveAppearance.performAsCurrentDrawingAppearance {
            accent = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? .clear
        }
        #expect(Self.isNear(try Self.selectionColor(of: month), accent))
    }

    @Test func aTintColoursTheSelectionOfEveryPart() throws {
        let harness = Self.graphical()
        harness.control.tintColor = Self.tint
        let month = harness.control.graphical.monthView

        #expect(month.tint == Self.tint && harness.control.graphical.clockView.tint == Self.tint)
        #expect(harness.field.tint == Self.tint && harness.control.overlay.tint == Self.tint)
        let drawn = try Self.selectionColor(of: month)
        #expect(Self.isNear(drawn, Self.tint), "\(drawn)")

        harness.control.tintColor = nil
        #expect(month.tint == nil)
        #expect(!Self.isNear(try Self.selectionColor(of: month), Self.tint))
    }

    @Test(arguments: [false, true])
    func aTintedSelectionIsDrawn(dark: Bool) throws {
        let harness = Self.graphical()
        harness.control.datePickerMode = .range
        harness.control.timeInterval = 4 * 86_400
        harness.control.tintColor = Self.tint
        let field = Harness()
        field.control.tintColor = Self.tint
        field.field.marksSelectionWithoutKeyWindow = true
        _ = Offscreen.window(holding: field.control).makeFirstResponder(field.field)
        let suffix = dark ? "-dark" : ""

        try Snapshot.write(harness.control.graphical, named: "graphical-tinted\(suffix)", dark: dark)
        try Snapshot.write(field.control, named: "field-tinted\(suffix)", dark: dark)
    }
}
