import AppKit
import MacDatePickerKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The text styles look like the other native inputs of macOS: the field like `NSTextField`, the
/// stepper like `NSStepper`, and their places like SwiftUI's number field with arrows, in a window
/// and in a form (#188). The native controls beside ours are drawn in windows that are never shown.
@Suite struct NativeInputLookTests {
    private typealias Harness = FieldHarness

    private static let sizes: [NSControl.ControlSize] = [.mini, .small, .regular, .large, .extraLarge]
    private static let swiftUISizes: [ControlSize] = [.mini, .small, .regular, .large, .extraLarge]

    /// A control in a text style at a control size, with the font SwiftUI gives at that size.
    private static func ours(
        _ size: NSControl.ControlSize, style: NSDatePicker.Style = .textField, locale: String = "en_US"
    ) -> Harness {
        let harness = Harness(.yearMonthDay, locale: locale)
        harness.control.datePickerStyle = style
        harness.control.controlSize = size
        harness.control.font = PickerStyle.Font.field(for: size)
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        return harness
    }

    /// A native text field with the same text and font, as wide as our box.
    private static func textField(beside harness: Harness) -> NSTextField {
        let field = NSTextField(string: harness.text)
        field.bezelStyle = .roundedBezel
        field.controlSize = harness.control.controlSize
        field.font = harness.control.font
        field.setFrameSize(
            CGSize(width: harness.control.intrinsicContentSize.width, height: field.intrinsicContentSize.height))
        return field
    }

    // MARK: Sizes and baseline

    @Test(arguments: 0..<5)
    func theFieldHasTheHeightAndTheBaselineOfTheNativeTextField(sizeIndex: Int) {
        let harness = Self.ours(Self.sizes[sizeIndex])
        let native = Self.textField(beside: harness)
        let ours = harness.control

        #expect(ours.intrinsicContentSize.height == native.frame.height, "native: \(native.frame.height)")
        #expect(
            ours.firstBaselineOffsetFromTop == native.firstBaselineOffsetFromTop,
            "native: \(native.firstBaselineOffsetFromTop), ours: \(ours.firstBaselineOffsetFromTop)")
        // The outline stands outside the alignment rectangle, as a native text field draws it
        // outside its frame.
        let insets = ours.alignmentRectInsets
        #expect([insets.top, insets.left, insets.bottom, insets.right] == [1, 1, 1, 1])
        #expect(ours.fittingSize.height == native.frame.height + 2)
    }

    /// A control made higher keeps its text in the middle, and reports its baseline there.
    @Test func theBaselineFollowsTheHeightOfTheControl() {
        let control = Self.ours(.regular).control
        let (fitted, height) = (control.firstBaselineOffsetFromTop, control.frame.height)

        control.setFrameSize(CGSize(width: control.frame.width, height: height + 40))

        #expect(control.firstBaselineOffsetFromTop == fitted + 20)
        #expect(control.lastBaselineOffsetFromBottom == height + 40 - 2 - fitted - 20)
    }

    /// The box has the fill and the outline of the native text field on a screen, read from a
    /// capture of macOS 27.2: an offscreen drawing gives the native field another outline. In dark
    /// the native field of macOS 26 is not shaded, as a shown window of macOS 26.7 gives it (#191).
    @Test(arguments: [(false, 255, 235), (true, 23, 39)])
    func theBoxHasTheColoursOfTheNativeTextFieldOnAScreen(dark: Bool, fill: Int, outline: Int) throws {
        let field = Self.ours(.regular).field
        let appearance = try #require(NSAppearance(named: dark ? .darkAqua : .aqua))
        field.appearance = appearance
        let page = try #require(Snapshot.page(of: field, on: appearance, scale: 1))
        func grey(_ row: Int) throws -> Int {
            Int((try #require(page.colorAt(x: 4 + page.pixelsWide / 2, y: row)).redComponent * 255).rounded())
        }

        var fill = fill
        if dark, #unavailable(macOS 27) { fill = 30 }
        let (drawnOutline, drawnFill) = (try grey(0), try grey(2))
        #expect(abs(drawnOutline - outline) <= 3, "outline \(drawnOutline)")
        #expect(abs(drawnFill - fill) <= 3, "fill \(drawnFill)")
    }

    /// The control lines up by what it draws: its accessibility frame and its stepper end where
    /// its alignment rectangle ends (#187).
    @Test(arguments: 0..<5, ["en_US", "he_IL"])
    func theControlEndsWhereItsStepperEnds(sizeIndex: Int, locale: String) {
        let harness = Self.ours(Self.sizes[sizeIndex], style: .textFieldAndStepper, locale: locale)
        let control = harness.control
        _ = Offscreen.window(holding: control)
        let aligned = control.alignmentRect(forFrame: control.frame)
        let stepper = control.convert(control.stepper.frame, to: control.superview)

        if locale == "he_IL" {
            #expect(stepper.minX == aligned.minX && control.stepper.frame.minX == 0)
        } else {
            #expect(stepper.maxX == aligned.maxX && control.stepper.frame.maxX == control.bounds.maxX)
        }
        let screen = control.window?.convertToScreen(control.superview?.convert(aligned, to: nil) ?? .zero)
        #expect(control.accessibilityFrame() == screen)
    }

    @Test(arguments: 0..<5)
    func theStepperIsDrawnWithTheSizeOfTheNativeOne(sizeIndex: Int) throws {
        let size = Self.sizes[sizeIndex]
        let native = NSStepper(frame: .zero)
        native.controlSize = size
        native.sizeToFit()
        let ours = Self.ours(size, style: .textFieldAndStepper).control.stepper

        #expect(ours.frame.width == native.frame.width)
        // Before macOS 27.3 the native stepper draws past its frame at the mini size, so the drawn rows are compared.
        // On macOS 26 it gives an empty picture with no window, so the rows hold only on macOS 27 (#191).
        if #available(macOS 27, *) {
            let theirs = try Self.rows(of: native)
            #expect(try Self.rows(of: ours).count == theirs.count, "native rows: \(theirs)")
        }
    }

    /// The rows a view draws its ground in, in pixels of the picture.
    private static func rows(of view: NSView) throws -> ClosedRange<Int> {
        let page = try page(of: view)
        let middle = page.pixelsWide / 2
        let ground = try #require(page.colorAt(x: 0, y: 0))
        let rows = (0..<page.pixelsHigh).filter { row in
            page.colorAt(x: middle, y: row).map { abs($0.redComponent - ground.redComponent) > 0.02 } ?? false
        }
        return try #require(rows.first)...(try #require(rows.last))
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

    /// The box and the text are drawn at the rows of the native text field, and the text starts in
    /// its column. Each glyph keeps the native distance to the next one, so no separator touches
    /// a number (#188).
    @Test(arguments: 0..<5, [1, 2])
    func theFieldIsDrawnAsTheNativeTextField(sizeIndex: Int, scale: Int) throws {
        let harness = Self.ours(Self.sizes[sizeIndex])
        let native = Self.textField(beside: harness)
        _ = Offscreen.window(holding: native, scale: CGFloat(scale))
        _ = Offscreen.window(holding: harness.control, scale: CGFloat(scale))

        let theirs = try Self.drawn(in: native, to: native.frame.width - 2)
        let ours = try Self.drawn(in: harness.control, to: harness.control.frame.width - 2)

        // Our view holds the outline, which the native one draws a point outside its frame.
        let outline = Self.pictureScale
        let shifted = { (range: ClosedRange<Int>) in (range.lowerBound - outline)...(range.upperBound - outline) }
        #expect(shifted(ours.bezel) == theirs.bezel, "native: \(theirs), ours: \(ours)")
        let tolerance = 2
        func near(_ one: ClosedRange<Int>, _ other: ClosedRange<Int>) -> Bool {
            abs(one.lowerBound - other.lowerBound) <= tolerance && abs(one.upperBound - other.upperBound) <= tolerance
        }
        #expect(near(shifted(ours.textRows), theirs.textRows), "native: \(theirs), ours: \(ours)")
        #expect(ours.textColumns.count == theirs.textColumns.count)
        for (our, their) in zip(ours.textColumns, theirs.textColumns) {
            #expect(near(shifted(our), their), "native: \(theirs), ours: \(ours)")
        }
    }

    // MARK: SwiftUI

    private static let date = Harness.date(2027, 1, 8)

    private static func pinned(_ view: some View) -> some View {
        view.environment(\.locale, Locale(identifier: "en_US")).environment(\.timeZone, .gmt)
    }

    private static let picker = MacDatePicker("Date", selection: .constant(date), displayedComponents: .date)

    /// Where the stepper stands, by the container of the picker.
    nonisolated struct Place: CustomTestStringConvertible, Sendable {
        var testDescription: String
        var isInBox: Bool
        var view: @MainActor @Sendable () -> AnyView
    }

    nonisolated static let places: [Place] = [
        Place(testDescription: "window", isInBox: false) { AnyView(picker) },
        Place(testDescription: "window, hidden label", isInBox: false) { AnyView(picker.labelsHidden()) },
        Place(testDescription: "columns form", isInBox: false) { AnyView(Form { picker }.formStyle(.columns)) },
        Place(testDescription: "grouped form, text aligned to the leading edge", isInBox: true) {
            AnyView(Form { picker }.formStyle(.grouped).multilineTextAlignment(.leading))
        },
        Place(testDescription: "window, text aligned to the trailing edge", isInBox: false) {
            AnyView(VStack { picker }.multilineTextAlignment(.trailing))
        },
        Place(testDescription: "columns form, text aligned to the trailing edge", isInBox: false) {
            AnyView(Form { picker }.formStyle(.columns).multilineTextAlignment(.trailing))
        },
        Place(testDescription: "window with a large font", isInBox: false) {
            AnyView(VStack { picker }.font(.largeTitle))
        },
        Place(testDescription: "grouped form with a large font", isInBox: true) {
            AnyView(Form { picker }.formStyle(.grouped).font(.largeTitle))
        },
        Place(testDescription: "group box", isInBox: false) { AnyView(GroupBox { picker }) },
        Place(testDescription: "grouped form", isInBox: true) { AnyView(Form { picker }.formStyle(.grouped)) },
        Place(testDescription: "grouped form, hidden label", isInBox: true) {
            AnyView(Form { picker.labelsHidden() }.formStyle(.grouped))
        },
        Place(testDescription: "grouped form, beside a text", isInBox: true) {
            AnyView(
                Form {
                    HStack {
                        Text("Date")
                        Spacer()
                        picker.labelsHidden()
                    }
                }.formStyle(.grouped))
        },
        Place(testDescription: "grouped form, labelled content", isInBox: true) {
            AnyView(Form { LabeledContent("Date") { picker.labelsHidden() } }.formStyle(.grouped))
        },
    ]

    /// As SwiftUI's number field with arrows: in a grouped form, and only there, the stepper
    /// stands inside the box.
    @Test(arguments: places)
    func theStepperStandsInTheBoxOnlyInAGroupedForm(place: Place) throws {
        let control = try Offscreen.control(hosting: Self.pinned(place.view()))
        control.layoutSubtreeIfNeeded()

        #expect(control.field.frame.contains(control.stepper.frame) == place.isInBox)
        #expect(control.stepper.drawsGround != place.isInBox)
        #expect(control.frame.size == control.fittingSize)
    }

    /// A row of a grouped form places the field where it places the native number field with
    /// arrows: at the same distance from the top of the form, so on its label's line and in the
    /// middle of the row (#186).
    @Test(arguments: 0..<5)
    func aFormPlacesTheFieldAsTheNativeNumberField(sizeIndex: Int) throws {
        let size = Self.swiftUISizes[sizeIndex]
        let ours = Self.pinned(Form { Self.picker.controlSize(size) }.formStyle(.grouped))
        let native = Self.pinned(
            Form { Stepper("Date", value: .constant(8.0), step: 1, format: .number).controlSize(size) }
                .formStyle(.grouped))

        let control = try Offscreen.control(hosting: ours)
        let textField = try Offscreen.view(of: NSTextField.self, hosting: native)
        let frame = try #require(control.superview).convert(control.alignmentRect(forFrame: control.frame), to: nil)
        let theirs = textField.convert(textField.bounds, to: nil)
        // On macOS 26 SwiftUI places its own number field elsewhere in the row at the large and extra
        // large sizes, so the line holds as the native one only on macOS 27 there (#191).
        if #available(macOS 27, *) {
            #expect(abs(frame.midY - theirs.midY) <= 1, "ours \(frame), native \(theirs)")
        } else if sizeIndex < 3 {
            #expect(abs(frame.midY - theirs.midY) <= 1, "ours \(frame), native \(theirs)")
        }
    }

    /// A duration is a field in the graphical style too, so it stands on its label's line.
    @Test func aDurationKeepsItsLineInEveryStyle() throws {
        func line(_ style: some MacDatePickerStyle) throws -> CGFloat {
            let picker = MacDatePicker("Length", duration: .constant(90)).macDatePickerStyle(style)
            let control = try Offscreen.control(hosting: Self.pinned(Form { picker }.formStyle(.grouped)))
            return try #require(control.superview).convert(control.frame, to: nil).midY
        }

        #expect(try line(.graphical) == line(.automatic))
    }

    @Test func theFocusEffectModifierRemovesTheRing() throws {
        let plain = try Offscreen.control(hosting: Self.pinned(Self.picker))
        let disabled = try Offscreen.control(hosting: Self.pinned(Self.picker.focusEffectDisabled()))

        #expect(plain.field.focusRingType != .none && disabled.field.focusRingType == .none)
    }

    /// The graphical style keeps one size at every control size (#95).
    @Test(arguments: 0..<5)
    func theGraphicalStyleIgnoresTheControlSize(sizeIndex: Int) throws {
        let picker = Self.picker.labelsHidden().macDatePickerStyle(.graphical)
        let sized = try Offscreen.control(hosting: Self.pinned(picker.controlSize(Self.swiftUISizes[sizeIndex])))
        let regular = try Offscreen.control(hosting: Self.pinned(picker))

        #expect(sized.fittingSize == regular.fittingSize)
    }
}
