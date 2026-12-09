import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// What the text styles draw, read from a bitmap, and the pictures for a person to look at.
@Suite struct TextStyleDrawingTests {
    private typealias Harness = FieldHarness

    private static func bitmap(of view: NSView) throws -> NSBitmapImageRep {
        view.layoutSubtreeIfNeeded()
        let bitmap = try Offscreen.picture(of: view)
        return bitmap
    }

    private static func colour(_ bitmap: NSBitmapImageRep, at point: CGPoint) throws -> NSColor {
        try #require(bitmap.colorAt(x: Int(point.x), y: Int(point.y))?.usingColorSpace(.deviceRGB))
    }

    /// A field that has the focus in a window that is never shown.
    private static func focused(_ harness: Harness) -> NSWindow {
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(harness.field)
        harness.field.marksSelectionWithoutKeyWindow = true
        return window
    }

    /// The native field marks its segment in the system's selected content colour, darker than
    /// the accent colour: (41, 98, 217) against (52, 120, 246) for the accent in one capture of
    /// macOS 27.2 (#37).
    @Test func theSelectedSegmentIsMarkedInTheNativeColourOnlyWithTheFocus() throws {
        let harness = Harness(.yearMonthDay)
        harness.field.appearance = NSAppearance(named: .aqua)
        let month = try #require(harness.field.rect(of: .month))
        let corner = CGPoint(x: month.minX + 1, y: month.midY)
        let plain = try Self.colour(Self.bitmap(of: harness.field), at: corner)

        _ = Self.focused(harness)
        let marked = try Self.colour(Self.bitmap(of: harness.field), at: corner)
        var native = NSColor.clear
        var accent = NSColor.clear
        harness.field.effectiveAppearance.performAsCurrentDrawingAppearance {
            native = NSColor.selectedContentBackgroundColor.usingColorSpace(.deviceRGB) ?? .clear
            accent = NSColor.controlAccentColor.usingColorSpace(.deviceRGB) ?? .clear
        }
        func apart(_ one: NSColor, _ other: NSColor) -> CGFloat {
            max(
                abs(one.redComponent - other.redComponent), abs(one.greenComponent - other.greenComponent),
                abs(one.blueComponent - other.blueComponent))
        }

        #expect(apart(marked, native) < 0.04, "\(marked) is not the native mark \(native)")
        #expect(apart(native, accent) > 0.04, "The runner's selected content colour is its accent colour")
        #expect(plain != marked)
    }

    /// The native text styles draw no ring around the field: their focus is the marked segment,
    /// and their `focusRingMaskBounds` is empty, also as first responder (#37).
    @Test func theFocusedFieldDrawsNoRingAsTheNativeField() throws {
        let harness = Harness(.yearMonthDay)
        let window = Self.focused(harness)
        let native = NSDatePicker(frame: CGRect(x: 0, y: 40, width: 160, height: 24))
        native.datePickerStyle = .textFieldAndStepper
        native.datePickerElements = .yearMonthDay
        let nativeWindow = Offscreen.window(holding: native)

        #expect(window.firstResponder === harness.field)
        #expect(nativeWindow.makeFirstResponder(native))
        #expect(native.focusRingMaskBounds.isEmpty)
        #expect(harness.field.focusRingMaskBounds.isEmpty)
        #expect(harness.control.focusRingMaskBounds.isEmpty)
    }

    @Test func theBezelOwnsTheFillAndTheBackgroundIsDrawnOnlyWithoutIt() throws {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.sizeToFit()
        harness.control.backgroundColor = .systemRed
        harness.control.drawsBackground = true
        let corner = CGPoint(x: 0, y: 0)

        // With the bezel the corner stays clear: the fill is rounded and not the background's.
        #expect(try Self.colour(Self.bitmap(of: harness.control), at: corner).alphaComponent == 0)

        harness.control.isBezeled = false
        let filled = try Self.colour(Self.bitmap(of: harness.control), at: corner)
        #expect(filled.alphaComponent == 1 && filled.redComponent > 0.8)

        harness.control.drawsBackground = false
        #expect(try Self.colour(Self.bitmap(of: harness.control), at: corner).alphaComponent == 0)

        // The border alone: a line on the edge and nothing inside.
        harness.control.isBordered = true
        let bordered = try Self.bitmap(of: harness.control)
        #expect(try Self.colour(bordered, at: corner).alphaComponent > 0)
        #expect(try Self.colour(bordered, at: CGPoint(x: 2, y: 2)).alphaComponent == 0)
    }

    @Test func theTextTakesTheTextColour() throws {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.isBezeled = false
        harness.control.textColor = .systemRed
        let bitmap = try Self.bitmap(of: harness.field)
        var reddest: CGFloat = 0
        for x in 0..<bitmap.pixelsWide {
            for y in 0..<bitmap.pixelsHigh {
                let colour = try Self.colour(bitmap, at: CGPoint(x: x, y: y))
                if colour.alphaComponent > 0.9 { reddest = max(reddest, colour.redComponent - colour.blueComponent) }
            }
        }

        #expect(reddest > 0.5)
    }

    @Test func thePicturesOfTheTextStyles() throws {
        let stepper = Harness([.yearMonthDay, .hourMinute])
        try Snapshot.write(stepper.control, named: "field-stepper")
        try Snapshot.write(stepper.control, named: "field-stepper-dark", dark: true)

        let field = Harness([.yearMonthDay, .hourMinute])
        field.control.datePickerStyle = .textField
        field.control.sizeToFit()
        try Snapshot.write(field.control, named: "field")

        let selected = Harness()
        let window = Self.focused(selected)
        selected.field.select(.day)
        try Snapshot.write(selected.control, named: "field-selected-segment")
        try Snapshot.write(selected.control, named: "field-selected-segment-dark", dark: true)
        selected.type("1", into: .minute)
        try Snapshot.write(selected.control, named: "field-typing")
        window.makeFirstResponder(nil)

        let disabled = Harness([.yearMonthDay, .hourMinute])
        disabled.control.isEnabled = false
        try Snapshot.write(disabled.control, named: "field-disabled")

        let hebrew = Harness(locale: "he_IL")
        try Snapshot.write(hebrew.control, named: "field-right-to-left-he")
        let arabic = Harness(locale: "ar_SA", calendar: .islamicUmmAlQura)
        try Snapshot.write(arabic.control, named: "field-right-to-left-ar")

        let pressed = Harness(.yearMonthDay)
        pressed.control.stepper.press(.up)
        try Snapshot.write(pressed.control, named: "field-stepper-pressed")
        pressed.control.stepper.release()

        for (size, name) in [
            (NSControl.ControlSize.mini, "mini"), (.small, "small"), (.large, "large"), (.extraLarge, "extra-large"),
        ] {
            let sized = Harness(.yearMonthDay)
            sized.control.controlSize = size
            sized.control.sizeToFit()
            try Snapshot.write(sized.control, named: "field-stepper-\(name)")
        }

        let japanese = Harness(.yearMonthDay, locale: "ja_JP", calendar: .japanese)
        try Snapshot.write(japanese.control, named: "field-japanese-era")
        let hebrewCalendar = Harness(.yearMonthDay, calendar: .hebrew)
        try Snapshot.write(hebrewCalendar.control, named: "field-hebrew-month-name")

        let plain = Harness(.yearMonthDay)
        plain.control.isBezeled = false
        plain.control.isBordered = true
        plain.control.drawsBackground = true
        try Snapshot.write(plain.control, named: "field-border-and-background")
    }

    /// A snapshot asserts in every run, with no folder named: a view that draws nothing on the
    /// window's background fails it ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
    @Test func aSnapshotFailsForAViewThatDrawsNothing() throws {
        let side: CGFloat = 20
        let empty = NSView(frame: CGRect(x: 0, y: 0, width: side, height: side))
        withKnownIssue("an empty view draws no pixel") {
            try Snapshot.write(empty, named: "empty-view")
        }

        try Snapshot.write(Harness(.yearMonthDay).control, named: "field-drawn")
    }
}
