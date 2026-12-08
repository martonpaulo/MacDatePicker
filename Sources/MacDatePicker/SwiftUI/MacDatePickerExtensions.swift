import AppKit
import SwiftUI

/// The extensions a view sets for the pickers inside it. The defaults are those of the control:
/// every extension off.
struct MacDatePickerExtensions {
    var minuteInterval = 1
    var roundsToMinuteInterval = true
    var canSelectDate: (@MainActor (Date) -> Bool)?
    var dayMark: (@MainActor (Date) -> MacDatePickerMark?)?
    var allowsMonthYearJump = false
    var clearsSelectedDateOnSecondClick = false

    func apply(to control: MacDatePickerControl) {
        if control.minuteInterval != minuteInterval { control.minuteInterval = minuteInterval }
        if control.roundsToMinuteInterval != roundsToMinuteInterval {
            control.roundsToMinuteInterval = roundsToMinuteInterval
        }
        if control.allowsMonthYearJump != allowsMonthYearJump { control.allowsMonthYearJump = allowsMonthYearJump }
        if control.clearsSelectedDateOnSecondClick != clearsSelectedDateOnSecondClick {
            control.clearsSelectedDateOnSecondClick = clearsSelectedDateOnSecondClick
        }
        // Two closures cannot be compared, so a rule is given again on each update of the view and
        // the month asks again for the days it shows. Without a rule nothing is set.
        if canSelectDate != nil || control.canSelectDate != nil { control.canSelectDate = canSelectDate }
        if dayMark != nil || control.dayMark != nil { control.dayMark = dayMark }
    }
}

extension EnvironmentValues {
    @Entry var macDatePickerExtensions = MacDatePickerExtensions()
}

extension View {
    private func macDatePickerExtension(_ change: @escaping (inout MacDatePickerExtensions) -> Void) -> some View {
        transformEnvironment(\.macDatePickerExtensions, transform: change)
    }

    /// Sets the step between the minutes of the `MacDatePicker` views inside this view, as
    /// `UIDatePicker.minuteInterval`: a divisor of 60 from 1 to 30. Any other value is ignored.
    /// - Parameter rounds: Whether the selection reads rounded down to the interval, as
    ///   `UIDatePicker.roundsToMinuteInterval`.
    public func macDatePickerMinuteInterval(_ minutes: Int, rounds: Bool = true) -> some View {
        macDatePickerExtension {
            $0.minuteInterval = minutes
            $0.roundsToMinuteInterval = rounds
        }
    }

    /// Decides which days the person can select in the month of the pickers inside this view, as
    /// `MacDatePickerControl.canSelectDate`. The rule is called with the first instant of a day
    /// and is asked again whenever the view updates.
    public func macDatePickerSelectableDates(_ canSelect: @escaping @MainActor (Date) -> Bool) -> some View {
        macDatePickerExtension { $0.canSelectDate = canSelect }
    }

    /// Gives the mark under each day number in the month of the pickers inside this view, as
    /// `MacDatePickerControl.dayMark`. It is asked again whenever the view updates, so a mark
    /// that depends on the view's state stays up to date.
    public func macDatePickerDayMarks(_ mark: @escaping @MainActor (Date) -> MacDatePickerMark?) -> some View {
        macDatePickerExtension { $0.dayMark = mark }
    }

    /// Lets a click on the month title of the pickers inside this view open the menu of months
    /// and years, as `MacDatePickerControl.allowsMonthYearJump`.
    public func macDatePickerMonthYearJump(_ isAllowed: Bool = true) -> some View {
        macDatePickerExtension { $0.allowsMonthYearJump = isAllowed }
    }

    /// Lets a second click on the selected day clear a picker bound to an optional date, as
    /// `MacDatePickerControl.clearsSelectedDateOnSecondClick`.
    public func macDatePickerClearsOnSecondClick(_ clears: Bool = true) -> some View {
        macDatePickerExtension { $0.clearsSelectedDateOnSecondClick = clears }
    }
}
