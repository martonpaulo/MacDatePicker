import AppKit
import MacDatePickerKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The field with its stepper takes the room of the native one: the same fitting size, the same
/// intrinsic content size inside the same alignment insets, in AppKit and in SwiftUI (#38).
@Suite struct StepperFieldSizeTests {
    private typealias Harness = FieldHarness

    private static let elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]
    private static let sizes: [NSControl.ControlSize] = [.mini, .small, .regular, .large, .extraLarge]

    private static func native(_ locale: String, _ size: NSControl.ControlSize) -> NSDatePicker {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let native = NSDatePicker(frame: .zero)
        native.calendar = calendar
        native.locale = Locale(identifier: locale)
        native.timeZone = .gmt
        native.datePickerStyle = .textFieldAndStepper
        native.datePickerElements = elements
        native.controlSize = size
        native.dateValue = Harness.date(2026, 12, 17)
        native.sizeToFit()
        return native
    }

    private static func describe(_ insets: NSEdgeInsets) -> String {
        "top \(insets.top), left \(insets.left), bottom \(insets.bottom), right \(insets.right)"
    }

    private static func same(_ one: NSEdgeInsets, _ other: NSEdgeInsets) -> Bool {
        one.top == other.top && one.left == other.left && one.bottom == other.bottom && one.right == other.right
    }

    @Test(arguments: 0..<5)
    func theStepperStyleHasTheNativeSizes(sizeIndex: Int) {
        let size = Self.sizes[sizeIndex]
        let harness = Harness(Self.elements)
        harness.control.datePickerStyle = .textFieldAndStepper
        harness.control.controlSize = size
        let native = Self.native("en_US", size)
        let ours = harness.control

        #expect(ours.fittingSize == native.fittingSize, "fitting at \(size.rawValue): \(native.fittingSize)")
        #expect(
            ours.intrinsicContentSize == native.intrinsicContentSize,
            "intrinsic at \(size.rawValue): \(native.intrinsicContentSize)")
        #expect(
            Self.same(ours.alignmentRectInsets, native.alignmentRectInsets),
            "insets at \(size.rawValue): \(Self.describe(native.alignmentRectInsets))")
    }

    /// A right-to-left locale puts the stepper and its inset on the left, as natively.
    @Test func aRightToLeftLocaleMovesTheInsetToTheLeft() {
        let harness = Harness(Self.elements, locale: "ar_SA")
        harness.control.datePickerStyle = .textFieldAndStepper
        let native = Self.native("ar_SA", .regular)

        #expect(
            Self.same(harness.control.alignmentRectInsets, native.alignmentRectInsets),
            "insets: \(Self.describe(native.alignmentRectInsets))")
    }

    @Test func theFieldAloneHasNoInsets() {
        let harness = Harness(Self.elements)
        harness.control.datePickerStyle = .textField

        #expect(Self.same(harness.control.alignmentRectInsets, NSEdgeInsetsZero))
        #expect(harness.control.intrinsicContentSize == harness.control.fittingSize)
    }

    /// SwiftUI lays out the stepper field in the room of the native `DatePicker`, so a label
    /// beside it has the same width left.
    @Test func swiftUIGivesTheStepperFieldTheRoomOfTheNativeOne() throws {
        let date = Harness.date(2026, 12, 17)
        let locale = Locale(identifier: "en_US")
        let native = NSHostingView(
            rootView: DatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().datePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        let ours = NSHostingView(
            rootView: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))

        #expect(ours.fittingSize == native.fittingSize, "native: \(native.fittingSize)")
        // The control keeps its whole fitting size as its frame, outside the room SwiftUI gives.
        let control = try Offscreen.control(
            hosting: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        #expect(control.frame.size == control.fittingSize, "frame: \(control.frame.size)")
    }

    /// Under each control size SwiftUI's `DatePicker` and `MacDatePicker` have the same font and
    /// field size in the text styles, and the graphical style keeps one size (#95).
    @Test(arguments: 0..<5)
    func swiftUIControlSizeGivesTheNativeFontAndSize(sizeIndex: Int) throws {
        let swiftUISizes: [ControlSize] = [.mini, .small, .regular, .large, .extraLarge]
        let size = swiftUISizes[sizeIndex]
        let date = Harness.date(2026, 12, 17)
        let locale = Locale(identifier: "en_US")
        let native = DatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
            .labelsHidden()
        let ours = MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
            .labelsHidden()
        let styles: [(name: String, native: AnyView, ours: AnyView)] = [
            (
                "stepper field", AnyView(native.datePickerStyle(.stepperField)),
                AnyView(ours.macDatePickerStyle(.stepperField))
            ),
            ("field", AnyView(native.datePickerStyle(.field)), AnyView(ours.macDatePickerStyle(.field))),
        ]
        for style in styles {
            let native = try Offscreen.view(
                of: NSDatePicker.self,
                hosting: style.native.controlSize(size).environment(\.locale, locale).environment(\.timeZone, .gmt))
            let ours = try Offscreen.control(
                hosting: style.ours.controlSize(size).environment(\.locale, locale).environment(\.timeZone, .gmt))

            #expect(ours.font?.pointSize == native.font?.pointSize, "\(style.name), font at \(sizeIndex)")
            #expect(ours.fittingSize == native.fittingSize, "\(style.name), native: \(native.fittingSize)")
        }

        let graphical = try Offscreen.control(
            hosting: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.graphical).controlSize(size)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        let regular = try Offscreen.control(
            hosting: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.graphical)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        #expect(graphical.fittingSize == regular.fittingSize)
    }

    // MARK: The drawn field

    /// The rows of a view's picture that hold the field's bezel and its text, in half points from
    /// the top of the view; a negative row is above the view's frame.
    private struct DrawnRows: Equatable, CustomStringConvertible {
        var bezel: ClosedRange<Int>
        var text: ClosedRange<Int>

        var description: String { "bezel \(bezel), text \(text)" }
    }

    private static let margin = 6
    private static let scale = 2

    /// A view drawn in the light appearance on the window's background, with a margin around it
    /// that shows what it draws outside its frame, at two pixels a point on every Mac.
    private static func page(of view: NSView) throws -> NSBitmapImageRep {
        let appearance = try #require(NSAppearance(named: .aqua))
        view.appearance = appearance
        let size = view.bounds.insetBy(dx: -CGFloat(margin), dy: -CGFloat(margin)).size
        let page = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
        page.size = size
        let context = try #require(NSGraphicsContext(bitmapImageRep: page))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        appearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            CGRect(origin: .zero, size: size).fill()
        }
        context.cgContext.translateBy(x: CGFloat(margin), y: CGFloat(margin))
        view.displayIgnoringOpacity(view.bounds, in: context)
        return page
    }

    /// The rows of the bezel and of the text in the columns of the field, left of `width` points.
    private static func drawnRows(of view: NSView, leftOf width: CGFloat) throws -> DrawnRows {
        let page = try page(of: view)
        let data = try #require(page.bitmapData)
        let samples = page.samplesPerPixel
        let background = (0..<3).map { Int(data[$0]) }
        var bezel: [Int] = []
        var text: [Int] = []
        for row in 0..<page.pixelsHigh {
            var differs = false
            var dark = false
            for column in 0..<(margin + Int(width)) * scale {
                let pixel = data + row * page.bytesPerRow + column * samples
                let channels = (0..<3).map { Int(pixel[$0]) }
                // A pixel of the bezel differs clearly from the background; one of the text is dark.
                if zip(channels, background).contains(where: { abs($0 - $1) > bezelDifference }) { differs = true }
                if channels.allSatisfy({ $0 < textDarkness }) { dark = true }
            }
            if differs { bezel.append(row - margin * scale) }
            if dark { text.append(row - margin * scale) }
        }
        return DrawnRows(
            bezel: try #require(bezel.first)...(try #require(bezel.last)),
            text: try #require(text.first)...(try #require(text.last)))
    }

    private static let bezelDifference = 10
    private static let textDarkness = 110

    /// Beside its stepper the field is drawn at the rows of the native field, and so is its text:
    /// on the bottom edge of the control at the small sizes, and a point past the stepper above
    /// and below at the large ones. Both controls stand in a window that is never shown, where
    /// the native field draws past its frame; the appearance, the scale, the locale, the time
    /// zone, the clock and the font are pinned (#144).
    @Test(arguments: 0..<5, [false, true])
    func theFieldBesideTheStepperIsDrawnAtTheRowsOfTheNativeOne(sizeIndex: Int, sizedFont: Bool) throws {
        let size = Self.sizes[sizeIndex]
        let native = Self.native("en_US", size)
        let harness = Harness(Self.elements, forcedClock: DateFieldFormat.HourCycle.forced(by: .standard))
        harness.control.datePickerStyle = .textFieldAndStepper
        harness.control.controlSize = size
        if sizedFont {
            // The fonts SwiftUI gives the two controls at a control size (#95).
            native.font = .systemFont(ofSize: NSFont.systemFontSize(for: size))
            harness.control.font = PickerStyle.Font.field(for: size)
        }
        native.sizeToFit()
        harness.control.sizeToFit()
        _ = Offscreen.window(holding: native)
        _ = Offscreen.window(holding: harness.control)
        harness.control.layoutSubtreeIfNeeded()
        try #require(harness.control.frame.height == native.frame.height)

        // The columns of the field in both controls: the native field ends where ours does or before.
        let width = harness.field.frame.width - FieldMetrics.stepperGap
        let ours = try Self.drawnRows(of: harness.control, leftOf: width)
        let theirs = try Self.drawnRows(of: native, leftOf: width)

        #expect(ours.bezel == theirs.bezel, "size \(size.rawValue), native: \(theirs)")
        // The rows of the text are compared on a screen of two pixels a point, where they were
        // measured. On GitHub's runner, whose screen has one, the native field draws its text
        // 2 points higher in its own height and 3 points lower at the large sizes, in the same
        // bezel; the cause is not known (#145).
        if harness.control.window?.backingScaleFactor == CGFloat(Self.scale) {
            #expect(ours.text == theirs.text, "size \(size.rawValue), native: \(theirs)")
        }
    }
}
