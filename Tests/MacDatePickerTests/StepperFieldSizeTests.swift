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

    /// What a view's picture holds in the columns of the field: the rows of the bezel and of the
    /// text, and the columns of each glyph of the text, in pixels of the picture from the top
    /// left corner of the view. A negative row is above the view's frame.
    private struct Drawn: Equatable, CustomStringConvertible {
        var bezel: ClosedRange<Int>
        var textRows: ClosedRange<Int>
        var textColumns: [ClosedRange<Int>]

        var description: String { "bezel \(bezel), text rows \(textRows), columns \(textColumns)" }
    }

    private static let margin = 6
    /// The pixels of the picture in a point: enough to tell a quarter of a pixel of a screen of
    /// two pixels a point.
    private static let pictureScale = 8
    private static let bezelDifference = 10
    private static let textDarkness = 110

    /// A view drawn in the light appearance on the window's background, with a margin around it
    /// that shows what it draws outside its frame, at the same scale on every Mac.
    private static func page(of view: NSView) throws -> NSBitmapImageRep {
        let appearance = try #require(NSAppearance(named: .aqua))
        view.appearance = appearance
        let size = view.bounds.insetBy(dx: -CGFloat(margin), dy: -CGFloat(margin)).size
        let page = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width) * pictureScale,
                pixelsHigh: Int(size.height) * pictureScale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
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

    /// What a view draws in the columns from `start` to `end`, in points of the view. The
    /// columns of the glyphs are counted from `start`.
    private static func drawn(in view: NSView, from start: CGFloat = 0, to end: CGFloat) throws -> Drawn {
        let page = try page(of: view)
        let data = try #require(page.bitmapData)
        let samples = page.samplesPerPixel
        let background = (0..<3).map { Int(data[$0]) }
        let first = start == 0 ? 0 : Int((CGFloat(margin) + start) * CGFloat(pictureScale))
        let origin = Int((CGFloat(margin) + start) * CGFloat(pictureScale))
        let columns = min(page.pixelsWide, Int((CGFloat(margin) + end) * CGFloat(pictureScale)))
        var bezel: [Int] = []
        var textRows: [Int] = []
        var darkColumns = [Bool](repeating: false, count: columns)
        for row in 0..<page.pixelsHigh {
            var differs = false
            var dark = false
            for column in first..<columns {
                let pixel = data + row * page.bytesPerRow + column * samples
                // A pixel of the bezel differs clearly from the background; one of the text is dark.
                if (0..<3).contains(where: { abs(Int(pixel[$0]) - background[$0]) > bezelDifference }) {
                    differs = true
                }
                if (0..<3).allSatisfy({ Int(pixel[$0]) < textDarkness }) {
                    dark = true
                    darkColumns[column] = true
                }
            }
            if differs { bezel.append(row - margin * pictureScale) }
            if dark { textRows.append(row - margin * pictureScale) }
        }
        var glyphs: [ClosedRange<Int>] = []
        var begin: Int?
        for (column, dark) in (darkColumns + [false]).enumerated() {
            if dark, begin == nil { begin = column }
            if !dark, let begun = begin {
                glyphs.append((begun - origin)...(column - 1 - origin))
                begin = nil
            }
        }
        return Drawn(
            bezel: try #require(bezel.first)...(try #require(bezel.last)),
            textRows: try #require(textRows.first)...(try #require(textRows.last)), textColumns: glyphs)
    }

    /// The first system version whose native field was measured with its text in the middle of
    /// the field: 27.2.1, on a Mac. On 27.0.1, the version of GitHub's `xcode-27` runner, the
    /// native field draws its text about 4 points above the bottom edge of the control at every
    /// control size: 2 points higher than the middle in a field of its own height, 3 and 7 points
    /// lower at the large and extra large sizes, in the same bezel. The scale of the window, a
    /// window or none, the layout pass and the other suites change nothing there (#145).
    private static let nativeTextIsCentred = ProcessInfo.processInfo.isOperatingSystemAtLeast(
        OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 0))

    /// One case of the drawn field: a control size, the default font or the font SwiftUI gives
    /// at that size (#95), and the pixels in a point of the window.
    nonisolated struct DrawnCase: CustomTestStringConvertible, Sendable {
        var sizeIndex: Int
        var sizedFont: Bool
        var scale: Int

        var testDescription: String { "size \(sizeIndex), sized font \(sizedFont), scale \(scale)" }

        static let all: [DrawnCase] = (0..<5).flatMap { size in
            [false, true].flatMap { font in [1, 2].map { DrawnCase(sizeIndex: size, sizedFont: font, scale: $0) } }
        }
    }

    /// Beside its stepper the field is drawn at the rows of the native field, and its text at
    /// the native rows and columns: the bezel on the bottom edge of the control at the small
    /// sizes and a point past the stepper above and below at the large ones, the text on the
    /// pixels of the window. Both controls stand in a window that is never shown, where the
    /// native field draws past its frame. Everything of the host that changes the picture is
    /// pinned: the appearance, the pixels in a point of the window and of the picture, the
    /// locale, the calendar, the time zone, the clock and the font (#144, #145). The line is read
    /// left to right: a right-to-left line has its own test below (#147).
    @Test(arguments: DrawnCase.all)
    func theFieldBesideTheStepperIsDrawnAsTheNativeOne(drawnCase: DrawnCase) throws {
        let size = Self.sizes[drawnCase.sizeIndex]
        let native = Self.native("en_US", size)
        let harness = Harness(Self.elements, forcedClock: DateFieldFormat.HourCycle.forced(by: .standard))
        harness.control.datePickerStyle = .textFieldAndStepper
        harness.control.controlSize = size
        if drawnCase.sizedFont {
            native.font = PickerStyle.Font.field(for: size)
            harness.control.font = PickerStyle.Font.field(for: size)
        }
        _ = Offscreen.window(holding: native, scale: CGFloat(drawnCase.scale))
        _ = Offscreen.window(holding: harness.control, scale: CGFloat(drawnCase.scale))
        native.sizeToFit()
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        try #require(harness.control.frame.size == native.frame.size)

        // The columns of the field in both controls: the native field ends where ours does or before.
        let width = harness.field.frame.width - FieldMetrics.stepperGap
        let theirs = try Self.drawn(in: native, to: width)
        let ours = try Self.drawn(in: harness.control, to: width)

        #expect(ours.bezel == theirs.bezel, "native: \(theirs)")
        if Self.nativeTextIsCentred {
            #expect(ours.textRows == theirs.textRows, "native: \(theirs)")
            #expect(ours.textColumns == theirs.textColumns, "native: \(theirs)")
        }
    }

    /// The points the native control draws its field to the right of ours in a right-to-left
    /// locale, past its own frame and its alignment rectangle, measured on macOS 27.2.1 at every
    /// control size and at 1 and 2 pixels a point. The owner chose to stay inside the frame, so
    /// this is the one accepted difference, here only; a macOS that changes it fails the test
    /// ([#147](https://github.com/martonpaulo/MacDatePicker/issues/147)).
    private static let nativeRightToLeftOverflow: CGFloat = 4
    /// How far a glyph may stand from the native one inside the field in a right-to-left line,
    /// in pixels of the picture: one point. The native sides of a part are measured to an eighth
    /// of a point for a left-to-right line only.
    private static let rightToLeftTolerance = pictureScale

    /// Whether two right-to-left lines hold the same glyphs between the same edges, each within
    /// `rightToLeftTolerance`: the same number of glyphs, the same widths in sorted order, the
    /// same first and last column. The order of the glyphs inside the line is not compared: the
    /// native field arranges the parts of a right-to-left date as the build of macOS decides, and
    /// the hosted runner's build arranges them differently from a Mac's, so a comparison glyph by
    /// glyph passed on one and failed on the other. The order is the product's own rule, held by
    /// `TextStyleTests` and `DateFieldSegmentsTests` ([#182](https://github.com/martonpaulo/MacDatePicker/issues/182)).
    private static func sameRightToLeftLine(_ ours: [ClosedRange<Int>], _ theirs: [ClosedRange<Int>]) -> Bool {
        guard ours.count == theirs.count, let first = ours.first, let last = ours.last,
            let theirFirst = theirs.first, let theirLast = theirs.last
        else { return ours.isEmpty && theirs.isEmpty }
        let tolerance = rightToLeftTolerance
        let widths = zip(ours.map(\.count).sorted(), theirs.map(\.count).sorted())
        return abs(first.lowerBound - theirFirst.lowerBound) <= tolerance
            && abs(last.upperBound - theirLast.upperBound) <= tolerance
            && widths.allSatisfy { abs($0 - $1) <= tolerance }
    }

    /// The columns of the line of the hosted runner whose native field arranged its parts
    /// differently from ours (run 48383401804): the same glyphs between the same edges.
    @Test func aRightToLeftLineIsComparedByItsGlyphsAndEdgesNotTheirOrder() {
        let theirs = [
            44...73, 102...151, 161...173, 204...233, 265...311, 321...333, 358...404, 420...471, 488...534,
            549...601, 606...619, 684...713, 744...792, 801...813, 838...887, 902...953,
        ]
        let ours = [
            44...73, 104...152, 161...173, 192...241, 255...306, 350...363, 396...425, 454...503, 513...525,
            556...585, 617...663, 673...685, 706...752, 767...818, 835...881, 896...948,
        ]
        #expect(Self.sameRightToLeftLine(ours, theirs))
        // A line that stands further left, or lacks a glyph, or holds a wider one, is still refused.
        #expect(!Self.sameRightToLeftLine(ours.map { ($0.lowerBound - 40)...($0.upperBound - 40) }, theirs))
        #expect(!Self.sameRightToLeftLine(Array(ours.dropLast()), theirs))
        #expect(!Self.sameRightToLeftLine(ours.map { $0.lowerBound...($0.upperBound + 20) }, theirs))
    }

    /// In a right-to-left locale the field stands inside the control's frame, beside the stepper
    /// at the left, and inside it the bezel and the text are drawn as the native field draws
    /// them 4 points further right: the same rows, the same glyphs, each within a point (#147).
    @Test(arguments: DrawnCase.all)
    func aRightToLeftFieldIsDrawnAsTheNativeOneInsideItsFrame(drawnCase: DrawnCase) throws {
        let size = Self.sizes[drawnCase.sizeIndex]
        let native = Self.native("he_IL", size)
        let harness = Harness(
            Self.elements, locale: "he_IL", forcedClock: DateFieldFormat.HourCycle.forced(by: .standard))
        harness.control.datePickerStyle = .textFieldAndStepper
        harness.control.controlSize = size
        if drawnCase.sizedFont {
            native.font = PickerStyle.Font.field(for: size)
            harness.control.font = PickerStyle.Font.field(for: size)
        }
        _ = Offscreen.window(holding: native, scale: CGFloat(drawnCase.scale))
        _ = Offscreen.window(holding: harness.control, scale: CGFloat(drawnCase.scale))
        native.sizeToFit()
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        try #require(harness.control.frame.size == native.frame.size)
        // Ours ends where the control ends; the native one is drawn past it.
        #expect(harness.field.frame.maxX == harness.control.bounds.maxX)

        let start = harness.field.frame.minX
        let end = harness.control.bounds.maxX
        let overflow = Self.nativeRightToLeftOverflow
        let theirs = try Self.drawn(in: native, from: start + overflow, to: end + overflow)
        let ours = try Self.drawn(in: harness.control, from: start, to: end)

        #expect(ours.bezel == theirs.bezel, "native: \(theirs)")
        if Self.nativeTextIsCentred {
            #expect(ours.textRows == theirs.textRows, "native: \(theirs)")
            #expect(
                Self.sameRightToLeftLine(ours.textColumns, theirs.textColumns),
                "native: \(theirs), ours: \(ours)")
        }
    }
}
