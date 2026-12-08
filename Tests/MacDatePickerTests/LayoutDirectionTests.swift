import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The order of the parts under a layout direction and a locale, in AppKit and in SwiftUI
/// (https://github.com/martonpaulo/MacDatePicker/issues/22).
///
/// The native control was drawn on macOS 27 with each pair: a layout direction moves nothing, and
/// the locale's own direction mirrors the month and puts the stepper on the left. The month stays
/// on the left of the clock in every case.
@Suite struct LayoutDirectionTests {
    private static let noon = Date(timeIntervalSinceReferenceDate: 818_337_600)
    private static let english = Locale(identifier: "en_US")
    private static let arabic = Locale(identifier: "ar")

    /// Where the parts of the graphical style are.
    private struct Order: Equatable, CustomStringConvertible {
        var firstDayIsAtTheRight: Bool
        var previousMonthIsAtTheRight: Bool
        var titleIsAtTheRight: Bool
        var monthIsLeftOfTheClock: Bool

        static func mirrored(_ isMirrored: Bool) -> Order {
            Order(
                firstDayIsAtTheRight: isMirrored, previousMonthIsAtTheRight: isMirrored,
                titleIsAtTheRight: isMirrored, monthIsLeftOfTheClock: true)
        }

        var description: String {
            "days \(firstDayIsAtTheRight), arrows \(previousMonthIsAtTheRight), title \(titleIsAtTheRight), "
                + "month first \(monthIsLeftOfTheClock)"
        }
    }

    private static func order(of control: MacDatePickerControl) -> Order {
        control.layoutSubtreeIfNeeded()
        let month = control.graphical.monthView
        return Order(
            firstDayIsAtTheRight: month.dayRect(at: 0).minX > month.dayRect(at: 6).minX,
            previousMonthIsAtTheRight: month.navigationRect(.previous).minX > month.navigationRect(.next).minX,
            titleIsAtTheRight: month.titleRect.midX > month.bounds.midX,
            monthIsLeftOfTheClock: month.frame.minX < control.graphical.clockView.frame.minX)
    }

    private static func appKit(
        _ locale: Locale, _ direction: NSUserInterfaceLayoutDirection, style: NSDatePicker.Style = .clockAndCalendar
    ) -> MacDatePickerControl {
        let control = MacDatePickerControl(frame: .zero)
        control.datePickerStyle = style
        control.datePickerElements = [.yearMonthDay, .hourMinute]
        control.locale = locale
        control.dateValue = noon
        control.userInterfaceLayoutDirection = direction
        control.frame.size = control.fittingSize
        return control
    }

    private static func swiftUI(_ locale: Locale, _ direction: LayoutDirection) throws -> MacDatePickerControl {
        try Offscreen.control(
            hosting: MacDatePicker("Date", selection: .constant(noon)).macDatePickerStyle(.graphical)
                .environment(\.locale, locale).environment(\.layoutDirection, direction))
    }

    @Test func theLocaleDecidesTheOrderAndALayoutDirectionMovesNothingInEitherForm() throws {
        for (locale, isMirrored) in [(Self.english, false), (Self.arabic, true)] {
            for isRightToLeft in [false, true] {
                let fromAppKit = Self.order(of: Self.appKit(locale, isRightToLeft ? .rightToLeft : .leftToRight))
                let fromSwiftUI = Self.order(of: try Self.swiftUI(locale, isRightToLeft ? .rightToLeft : .leftToRight))
                let step = Comment(rawValue: "\(locale.identifier), right to left \(isRightToLeft)")

                #expect(fromAppKit == .mirrored(isMirrored), step)
                #expect(fromSwiftUI == fromAppKit, step)
            }
        }
    }

    @Test func aLayoutDirectionLeavesTheStepperOnTheSideOfTheLocale() {
        for (locale, isMirrored) in [(Self.english, false), (Self.arabic, true)] {
            for direction in [NSUserInterfaceLayoutDirection.leftToRight, .rightToLeft] {
                let control = Self.appKit(locale, direction, style: .textFieldAndStepper)
                control.layoutSubtreeIfNeeded()
                #expect((control.stepper.frame.minX < control.field.frame.minX) == isMirrored)
            }
        }
    }

    /// The pixels of the control with each layout direction are the same, as the native control's.
    @Test func bothLayoutDirectionsDrawTheSamePicture() throws {
        func picture(_ view: NSView) throws -> Data {
            let window = Offscreen.window(holding: view)
            window.appearance = NSAppearance(named: .aqua)
            view.layoutSubtreeIfNeeded()
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            return try #require(bitmap.representation(using: .png, properties: [:]))
        }
        func native(_ locale: Locale, _ direction: NSUserInterfaceLayoutDirection) -> NSDatePicker {
            let picker = NSDatePicker()
            picker.datePickerStyle = .clockAndCalendar
            picker.datePickerElements = [.yearMonthDay, .hourMinute]
            picker.locale = locale
            picker.dateValue = Self.noon
            picker.userInterfaceLayoutDirection = direction
            picker.sizeToFit()
            return picker
        }

        for locale in [Self.english, Self.arabic] {
            #expect(try picture(native(locale, .leftToRight)) == picture(native(locale, .rightToLeft)))
            #expect(try picture(Self.appKit(locale, .leftToRight)) == picture(Self.appKit(locale, .rightToLeft)))
        }
        #expect(try picture(Self.appKit(Self.english, .leftToRight)) != picture(Self.appKit(Self.arabic, .leftToRight)))
    }
}
