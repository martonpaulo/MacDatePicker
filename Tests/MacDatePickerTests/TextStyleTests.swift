import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The text styles as a whole: sizes, the stepper, the reading direction, the calendar overlay
/// and what assistive technology sees.
@Suite struct TextStyleTests {
    private typealias Harness = FieldHarness

    private static let dateAndTime: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]

    // MARK: Sizes

    /// A field with an era keeps the room of the widest one: two ideographs for the Japanese
    /// calendar in every locale (#42).
    @Test func aFieldWithAnEraKeepsOneRoomForEveryEra() {
        let harness = Harness(.yearMonthDay, locale: "ja_JP", calendar: .japanese)
        harness.control.datePickerStyle = .textField
        let size = harness.control.intrinsicContentSize

        for year in [1900, 1920, 1950, 2000, 2026] {
            harness.control.dateValue = Harness.date(year, 6, 1)
            #expect(harness.control.intrinsicContentSize == size, "\(year)")
        }
    }

    /// The stepper's sizes are read by the control size's name, not by a position in a list, so
    /// every size has values of its own and the sizes grow with the control size (#65).
    @Test func everyControlSizeHasAStepperOfItsOwn() {
        let sizes: [NSControl.ControlSize] = [.mini, .small, .regular, .large, .extraLarge]
        let steppers = sizes.map(PickerPrimitive.NativeField.size(for:))

        #expect(Set(steppers.map(\.stepper.width)).count == sizes.count)
        #expect(steppers.map(\.glyphSize) == steppers.map(\.glyphSize).sorted())
        #expect(steppers.map(\.stepper.height) == steppers.map(\.stepper.height).sorted())
    }

    @Test func theSizeDoesNotChangeWithTheDate() {
        let cases: [(String, Calendar.Identifier)] = [
            ("en_US", .gregorian), ("de_DE", .gregorian), ("ko_KR", .gregorian), ("en_US", .hebrew),
            ("ja_JP", .japanese), ("fa_IR", .persian), ("ar_SA", .islamicUmmAlQura),
        ]
        for (locale, calendar) in cases {
            let harness = Harness(locale: locale, calendar: calendar)
            harness.start(at: Harness.date(2026, 1, 1, 1, 1, 1))
            let narrow = harness.control.intrinsicContentSize
            let frames = harness.field.segmentRects()

            for date in [Harness.date(2026, 12, 28, 22, 58, 58), Harness.date(2027, 3, 20, 10, 0, 0)] {
                harness.control.dateValue = date
                #expect(harness.control.intrinsicContentSize == narrow)
                #expect(harness.field.segmentRects() == frames)
            }
        }
    }

    @Test func aLargerFontMakesTheFieldLarger() {
        let harness = Harness(Self.dateAndTime)
        let regular = harness.control.intrinsicContentSize

        harness.control.font = .systemFont(ofSize: 20)

        #expect(harness.control.intrinsicContentSize.height > regular.height)
        #expect(harness.control.intrinsicContentSize.width > regular.width)
    }

    @Test func theTextIsPinnedToTheLeadingEdgeOfAWiderFrame() throws {
        let harness = Harness(.yearMonthDay)
        let fitted = try #require(harness.field.rect(of: .month))

        harness.control.setFrameSize(CGSize(width: 300, height: 40))
        harness.control.layoutSubtreeIfNeeded()

        #expect(harness.field.rect(of: .month)?.minX == fitted.minX)
        // Both parts stay centred in the higher frame (#188).
        #expect(harness.field.frame.midY == 20 && harness.control.stepper.frame.midY == 20)
    }

    // MARK: Styles

    @Test func eachStyleShowsItsParts() throws {
        let harness = Harness()
        // A text style makes no month and no clock until something reads them (#61).
        #expect(harness.control.madeGraphical == nil)
        #expect(!harness.control.subviews.contains { $0 is GraphicalPickerView })
        let graphical = harness.control.graphical
        #expect(harness.control.subviews.first === graphical)

        #expect(graphical.isHidden && !harness.field.isHidden && !harness.control.stepper.isHidden)

        harness.control.datePickerStyle = .textField
        #expect(graphical.isHidden && !harness.field.isHidden && harness.control.stepper.isHidden)

        harness.control.datePickerStyle = .clockAndCalendar
        #expect(!graphical.isHidden && harness.field.isHidden && harness.control.stepper.isHidden)
        #expect(harness.control.intrinsicContentSize == graphical.intrinsicContentSize)
        // The part a style shows holds the value set while another style was shown.
        #expect(graphical.model.date == Harness.date(2026, 12, 17))
    }

    /// The month and the clock made when the graphical style first shows them hold every setting
    /// given while a text style was shown (#61).
    @Test func theGraphicalViewMadeLaterHoldsEverySettingGivenBefore() throws {
        let harness = Harness()
        let tint = NSColor(srgbRed: 0.8, green: 0.1, blue: 0.6, alpha: 1)
        harness.control.tintColor = tint
        harness.control.allowsMonthYearJump = true
        harness.control.allowsDeselectingDate = true
        harness.control.canSelectDate = { _ in true }
        harness.control.isEnabled = false
        #expect(harness.control.madeGraphical == nil)

        harness.control.datePickerStyle = .clockAndCalendar

        let graphical = try #require(harness.control.madeGraphical)
        #expect(graphical.monthView.tint == tint && graphical.clockView.tint == tint)
        #expect(graphical.monthView.model.jumps && graphical.monthView.model.deselects)
        #expect(graphical.monthView.dayRules.canSelect != nil)
        #expect(!graphical.isEnabled && !graphical.isHidden && harness.field.isHidden)
        #expect(graphical.model.date == Harness.date(2026, 12, 17))
    }

    @Test func theStepperStandsAfterTheFieldWithTheNativeGap() {
        let harness = Harness()
        let stepper = harness.control.stepper

        // The gap is counted from the box, and the outline takes one of its points.
        #expect(stepper.frame.minX == harness.field.frame.maxX + 2)
        #expect(stepper.frame.maxX == harness.control.bounds.maxX)
        #expect(stepper.frame.size == CGSize(width: 20, height: 24))

        // Without the bezel there is no outline, and no box to hold the stepper.
        harness.control.isBezeled = false
        harness.control.stepperStandsInField = true
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        #expect(stepper.frame.minX == harness.field.frame.maxX + 3 && stepper.drawsGround)
    }

    @Test func turningOneFrameSwitchOffTurnsTheOtherOff() {
        let harness = Harness()

        harness.control.isBordered = false
        #expect(!harness.control.isBezeled && !harness.control.isBordered)

        harness.control.isBordered = true
        #expect(harness.field.look.isBordered && !harness.field.look.isBezeled)

        harness.control.isBezeled = true
        harness.control.isBezeled = false
        #expect(!harness.control.isBordered)
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/20
    @Test func theTwoFrameSwitchesReadAsTheNativeOnesAfterEveryPairOfChanges() {
        typealias Change = (name: String, native: (NSDatePicker) -> Void, ours: (MacDatePickerControl) -> Void)
        let changes: [Change] = [
            ("bezel on", { $0.isBezeled = true }, { $0.isBezeled = true }),
            ("bezel off", { $0.isBezeled = false }, { $0.isBezeled = false }),
            ("border on", { $0.isBordered = true }, { $0.isBordered = true }),
            ("border off", { $0.isBordered = false }, { $0.isBordered = false }),
        ]

        for first in changes {
            for second in changes {
                let native = NSDatePicker()
                let ours = MacDatePickerControl(frame: .zero)
                for change in [first, second] {
                    change.native(native)
                    change.ours(ours)
                    let step = Comment(rawValue: "\(first.name), \(second.name), after \(change.name)")
                    #expect(ours.isBezeled == native.isBezeled, step)
                    #expect(ours.isBordered == native.isBordered, step)
                }
            }
        }
    }

    @Test func aDisabledControlDimsEverythingAndRefusesTheFocus() {
        let harness = Harness()

        harness.control.isEnabled = false

        #expect(harness.field.alphaValue < 1 && harness.control.stepper.alphaValue < 1)
        #expect(!harness.field.acceptsFirstResponder)
        harness.control.stepper.press(.up)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
    }

    // MARK: Pointer

    @Test func aPressSelectsTheSegmentUnderIt() throws {
        let harness = Harness()
        let day = try #require(harness.field.rect(of: .day))
        let year = try #require(harness.field.rect(of: .year))

        harness.field.press(at: CGPoint(x: day.midX, y: day.midY))
        #expect(harness.field.selectedPart == .day)
        // On the fixed text after the year, and past the end of the text: the nearest segment.
        harness.field.press(at: CGPoint(x: year.maxX + 1, y: year.midY))
        #expect(harness.field.selectedPart == .year)
        harness.field.press(at: CGPoint(x: harness.field.bounds.maxX + 50, y: 0))
        #expect(harness.field.selectedPart == .dayPeriod)
    }

    // MARK: Stepper

    @Test func theStepperStepsTheSelectedSegmentAndTheFirstOneAtTheStart() {
        let harness = Harness()
        let stepper = harness.control.stepper

        stepper.press(.up)
        stepper.release()
        #expect(harness.control.dateValue == Harness.date(2027, 1, 17) && harness.receiver.actions == 1)

        harness.field.select(.minute)
        stepper.press(.down)
        stepper.release()
        #expect(harness.control.dateValue == Harness.date(2027, 1, 17, 15, 29))
    }

    @Test func aHeldPressRepeatsUntilItIsReleased() {
        let harness = Harness()
        let stepper = harness.control.stepper
        harness.field.select(.day)

        stepper.press(.up)
        #expect(stepper.pressed == .up && harness.time.isRepeating)
        harness.time.fire()
        harness.time.fire()
        #expect(harness.control.dateValue == Harness.date(2026, 12, 20) && harness.receiver.actions == 3)

        stepper.release()
        harness.time.fire()
        #expect(stepper.pressed == nil && !harness.time.isRepeating)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 20))
    }

    /// A view removed from its window gets no release, so the held press ends with the removal (#62).
    @Test func aHeldPressStopsWhenTheStepperLeavesItsWindow() {
        let harness = Harness()
        let stepper = harness.control.stepper
        let window = Offscreen.window(holding: harness.control)
        harness.field.select(.day)

        stepper.press(.up)
        #expect(stepper.pressed == .up && harness.time.isRepeating)
        harness.control.removeFromSuperview()
        harness.time.fire()

        #expect(stepper.pressed == nil && !harness.time.isRepeating)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 18) && harness.receiver.actions == 1)
        #expect(window.contentView?.subviews.isEmpty == true)
    }

    @Test func eachHalfOfTheStepperIsOneArrow() {
        let stepper = Harness().control.stepper

        #expect(stepper.step(at: CGPoint(x: stepper.bounds.midX, y: 1)) == .up)
        #expect(stepper.step(at: CGPoint(x: stepper.bounds.midX, y: stepper.bounds.maxY - 1)) == .down)
    }

    @Test func aStepMakesADigitThatWaitsFinalFirst() {
        let harness = Harness()
        harness.type("1", into: .month)

        harness.control.stepper.press(.up)
        harness.control.stepper.release()

        #expect(harness.control.dateValue == Harness.date(2026, 2, 17) && harness.receiver.actions == 2)
    }

    // MARK: Right to left

    @Test func aRightToLeftLocalePutsTheStepperBeforeTheField() {
        let harness = Harness(locale: "he_IL")

        #expect(harness.field.segments.isRightToLeft)
        #expect(harness.control.stepper.frame.minX == 0)
        #expect(harness.field.frame.minX == harness.control.stepper.frame.maxX + 2)
    }

    @Test func aRightToLeftFieldKeepsEachNumberLeftToRight() throws {
        let harness = Harness(locale: "he_IL")
        let drawn = harness.field.drawnParts
        let hour = try #require(drawn.firstIndex(of: .hour))
        let minute = try #require(drawn.firstIndex(of: .minute))
        let second = try #require(drawn.firstIndex(of: .second))
        let day = try #require(drawn.firstIndex(of: .day))

        // The time is drawn to the left of the date, as natively, and reads left to right.
        #expect(hour < minute && minute < second && second < day)
        #expect(Set(drawn) == Set(harness.field.segments.fields))
        // The text ends at the right edge, where the locale's reading starts: the outline, then
        // the room before the text.
        let rects = harness.field.segmentRects()
        let end = try #require(rects.map(\.maxX).max())
        #expect(abs(end - (harness.field.bounds.maxX - 7)) < 0.01)
    }

    @Test func theArrowsFollowThePictureAndTheSelectionStartsInReadingOrder() {
        let harness = Harness(locale: "he_IL")
        let drawn = harness.field.drawnParts

        #expect(harness.field.selectedPart == harness.field.segments.fields.first)
        harness.field.select(.hour)
        harness.press(.right)
        #expect(harness.field.selectedPart == .minute)
        harness.field.select(drawn.last)
        harness.press(.right)
        #expect(harness.field.selectedPart == drawn.first)
    }

    // MARK: Calendar overlay

    @Test func theOverlayShowsTheMonthForADateSegmentAndADayPickedThereChangesTheValue() throws {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        #expect(harness.control.overlay.monthView == nil)

        #expect(window.makeFirstResponder(harness.field))
        let month = try #require(harness.control.overlay.monthView)
        #expect(month.model.selection?.lowerBound == Harness.date(2026, 12, 17))
        // The month draws its own surface in the overlay's clear panel (#51).
        #expect(month.isBezeled)

        // 10 December, in the second week of the grid.
        let index = try #require(month.grid.days.firstIndex { $0.label == "10" && $0.isInDisplayedMonth })
        month.press(dayAt: index)

        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
        #expect(harness.receiver.actions == 1)
        #expect(harness.text(of: .day) == "10")
    }

    @Test func theOverlayClosesForATimeSegmentAndWhenTheFocusLeaves() {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        #expect(window.makeFirstResponder(harness.field))

        harness.field.select(.hour)
        #expect(harness.control.overlay.monthView == nil)
        harness.field.select(.year)
        #expect(harness.control.overlay.monthView != nil)

        #expect(window.makeFirstResponder(nil))
        #expect(harness.control.overlay.monthView == nil)
    }

    /// AppKit gives the focus to the window when the focused view leaves it, and does not ask
    /// the view to resign.
    @Test func aFieldTakenOutOfItsWindowNoLongerHasTheFocus() {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        harness.field.marksSelectionWithoutKeyWindow = true
        #expect(window.makeFirstResponder(harness.field))
        harness.type("1", into: .day)
        #expect(harness.field.marksSelection && harness.control.overlay.monthView != nil)

        harness.control.removeFromSuperview()
        #expect(!harness.field.isFocused && harness.field.entry == nil)
        #expect(harness.control.overlay.monthView == nil)

        window.contentView?.addSubview(harness.control)
        #expect(!harness.field.marksSelection && window.firstResponder !== harness.field)
    }

    @Test func theOverlayTakesTheLimitsAndFollowsTheKeys() throws {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        harness.control.maxDate = Harness.date(2026, 12, 20)
        #expect(window.makeFirstResponder(harness.field))

        harness.press(.down)

        let month = try #require(harness.control.overlay.monthView)
        #expect(month.model.allowed?.upperBound == Harness.date(2026, 12, 20))
        #expect(month.model.selection?.lowerBound == Harness.date(2026, 11, 17))
        #expect(month.model.displayedMonth == Harness.date(2026, 11, 17))
    }

    @Test func noOverlayWithoutTheSwitchOrInTheGraphicalStyle() {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)

        #expect(window.makeFirstResponder(harness.field))
        #expect(harness.control.overlay.monthView == nil)

        harness.control.presentsCalendarOverlay = true
        #expect(harness.control.overlay.monthView != nil)
        harness.control.datePickerStyle = .clockAndCalendar
        #expect(harness.control.overlay.monthView == nil)
    }

    // MARK: Accessibility

    @Test func everySegmentIsAnAdjustableElementWithANameAndAValue() {
        let harness = Harness()
        let children = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []

        #expect(
            children.map { $0.accessibilityLabel() } == ["month", "day", "year", "hour", "minute", "second", "AM/PM"])
        #expect(children.map { $0.accessibilityValue() as? String } == ["12", "17", "2026", "3", "30", "20", "PM"])
        #expect(children.allSatisfy { $0.accessibilityRole() == .incrementor })
        #expect(children.map { $0.isAccessibilitySelected() } == [true] + Array(repeating: false, count: 6))
        #expect(harness.field.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(harness.field.accessibilityValueDescription() == "12/17/2026, 3:30:20\u{202F}PM")
    }

    @Test func theNamesOfTheSegmentsComeFromTheLocale() {
        let harness = Harness(.yearMonthDay, locale: "pt_BR")
        let children = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []

        #expect(children.map { $0.accessibilityLabel() } == ["dia", "mês", "ano"])
    }

    @Test func anElementStepsItsOwnSegmentAndTheChildrenAreBuiltOnlyWhenAsked() throws {
        let harness = Harness()
        let children = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        let day = try #require(children.dropFirst().first)
        #expect(!harness.field.accessibilityIsStale)

        #expect(day.accessibilityPerformIncrement())

        #expect(harness.control.dateValue == Harness.date(2026, 12, 18) && harness.receiver.actions == 1)
        #expect(harness.field.selectedPart == .day)
        #expect(harness.field.accessibilityIsStale)
        let rebuilt = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        #expect(rebuilt.dropFirst().first?.accessibilityValue() as? String == "18")
    }

    @Test func theStepperOffersIncrementAndDecrement() {
        let harness = Harness()
        let stepper = harness.control.stepper
        harness.field.select(.year)

        #expect(stepper.accessibilityRole() == .incrementor)
        #expect(stepper.accessibilityPerformIncrement() && stepper.accessibilityPerformDecrement())
        #expect(stepper.accessibilityPerformDecrement())
        #expect(harness.control.dateValue == Harness.date(2025, 12, 17))

        harness.control.isEnabled = false
        #expect(!stepper.accessibilityPerformIncrement())
    }
}
