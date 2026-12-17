import AppKit
import SwiftUI

/// What a view sets for the pickers inside it beyond the arguments of `DatePicker`: the frame and
/// the colours that AppKit's control has and SwiftUI's lacks, and the extensions. The defaults are
/// those of the control: the native frame and colours, and every extension off.
struct MacDatePickerExtensions {
    var isBezeled = true
    var isBordered = false
    /// The background of the text styles, or `nil` to draw none.
    var backgroundColor: NSColor?
    /// The colour of the text of the text styles, or `nil` for the control's own.
    var textColor: NSColor?
    /// Whether a picker that shows the time shows its seconds too.
    var showsSeconds = false
    var fieldFormat: MacDatePickerFieldFormat?
    var allowsCopyAndPaste = true
    var allowsUndo = false
    var minuteInterval = 1
    var roundsToMinuteInterval = true
    var canSelectDate: (@MainActor (Date) -> Bool)?
    var dayMark: (@MainActor (Date) -> MacDatePickerMark?)?
    var allowsMonthYearJump = false
    var allowsDeselectingDate = false
    /// The selected segment of the field, read and written by the view.
    var selectedElement: Binding<MacDatePickerElement?>?
    /// The month the graphical style shows, read and written by the view.
    var visibleDateComponents: Binding<DateComponents>?

    /// The elements of a picker with the seconds asked for here. A picker of a date alone gets
    /// no time.
    func elements(_ elements: NSDatePicker.ElementFlags) -> NSDatePicker.ElementFlags {
        showsSeconds && elements.contains(.hourMinute) ? elements.union(.hourMinuteSecond) : elements
    }

    /// - Parameter givesDayRules: Whether the rules about single days are given again. An update
    ///   that the person's own change caused gives none: the rules cannot have changed, and each
    ///   time they are given the month asks again about every day it shows (#61).
    func apply(to control: MacDatePickerControl, givesDayRules: Bool = true) {
        // The control has one frame at a time, and a border asked for here replaces the bezel.
        if isBordered {
            if !control.isBordered { control.isBordered = true }
        } else if control.isBordered || control.isBezeled != isBezeled {
            control.isBezeled = isBezeled
        }
        if control.drawsBackground != (backgroundColor != nil) { control.drawsBackground = backgroundColor != nil }
        let background = backgroundColor ?? PickerStyle.Color.surface
        if control.backgroundColor != background { control.backgroundColor = background }
        let text = textColor ?? PickerStyle.Color.controlText
        if control.textColor != text { control.textColor = text }
        if control.fieldFormat != fieldFormat { control.fieldFormat = fieldFormat }
        if control.minuteInterval != minuteInterval { control.minuteInterval = minuteInterval }
        applySwitches(to: control)
        // Two closures cannot be compared, so a rule is given again on each update of the view that
        // the person did not cause, and the month asks again for the days it shows. Without a
        // rule nothing is set.
        if givesDayRules {
            if canSelectDate != nil || control.canSelectDate != nil { control.canSelectDate = canSelectDate }
            if dayMark != nil || control.dayMark != nil { control.dayMark = dayMark }
        }
        applyBindings(to: control)
    }

    /// The values the view reads and writes: each is set, and the person's changes write it back.
    private func applyBindings(to control: MacDatePickerControl) {
        if let selectedElement {
            let wanted = selectedElement.wrappedValue
            if control.selectedElement != wanted { control.selectedElement = wanted }
            control.selectedElementDidChange = { selectedElement.wrappedValue = $0 }
        } else if control.selectedElementDidChange != nil {
            control.selectedElementDidChange = nil
        }
        if let visibleDateComponents {
            // Only a value the app changed is shown: the binding still holds the month before a
            // date set in code showed its own until the host writes it (#169). The control ignores
            // components that name no month and shows a month it already shows without drawing
            // again.
            let wanted = visibleDateComponents.wrappedValue
            if wanted != control.visibleMonthOfBinding {
                control.visibleMonthOfBinding = wanted
                control.visibleDateComponents = wanted
            }
            control.visibleDateComponentsDidChange = { [weak control] month in
                // A binding that keeps no write, such as a constant, shows its month again.
                control?.visibleMonthOfBinding = month
                visibleDateComponents.wrappedValue = month
            }
        } else if control.visibleDateComponentsDidChange != nil {
            control.visibleDateComponentsDidChange = nil
            control.visibleMonthOfBinding = nil
        }
    }

    /// Sets each on-off switch of the control that differs, so an unchanged one changes nothing.
    private func applySwitches(to control: MacDatePickerControl) {
        let switches: [(ReferenceWritableKeyPath<MacDatePickerControl, Bool>, Bool)] = [
            (\.allowsCopyAndPaste, allowsCopyAndPaste),
            (\.allowsUndo, allowsUndo),
            (\.roundsToMinuteInterval, roundsToMinuteInterval),
            (\.allowsMonthYearJump, allowsMonthYearJump),
            (\.allowsDeselectingDate, allowsDeselectingDate),
        ]
        for (keyPath, value) in switches where control[keyPath: keyPath] != value {
            control[keyPath: keyPath] = value
        }
    }
}

extension EnvironmentValues {
    @Entry var macDatePickerExtensions = MacDatePickerExtensions()
}

extension View {
    private func macDatePickerExtension(_ change: @escaping (inout MacDatePickerExtensions) -> Void) -> some View {
        transformEnvironment(\.macDatePickerExtensions, transform: change)
    }

    /// Sets whether the `MacDatePicker` views inside this view draw their surface and outline, as
    /// `NSDatePicker.isBezeled`. SwiftUI's `DatePicker` has no such choice. Without the bezel a
    /// picker has no frame, unless `macDatePickerBordered()` gives it a border.
    public func macDatePickerBezeled(_ isBezeled: Bool = true) -> some View {
        macDatePickerExtension { $0.isBezeled = isBezeled }
    }

    /// Sets whether the text styles of the `MacDatePicker` views inside this view draw a plain
    /// border in place of the bezel, as `NSDatePicker.isBordered` set to `true`. The border
    /// replaces the bezel, as natively, so it needs no `macDatePickerBezeled(false)` and the two
    /// modifiers give the same picker in either order. `false`, the default, leaves the frame to
    /// `macDatePickerBezeled(_:)`.
    public func macDatePickerBordered(_ isBordered: Bool = true) -> some View {
        macDatePickerExtension { $0.isBordered = isBordered }
    }

    /// Fills the background of the text styles of the `MacDatePicker` views inside this view when
    /// they have no bezel, as `NSDatePicker.drawsBackground` with `backgroundColor`. `nil` draws
    /// no background, the native default.
    public func macDatePickerBackground(_ color: Color?) -> some View {
        macDatePickerExtension { $0.backgroundColor = color.map(appKitColor) }
    }

    /// Sets the colour of the text of the text styles of the `MacDatePicker` views inside this
    /// view, as `NSDatePicker.textColor`. `nil` gives the control's own colour.
    public func macDatePickerTextColor(_ color: Color?) -> some View {
        macDatePickerExtension { $0.textColor = color.map(appKitColor) }
    }

    /// Sets whether the `MacDatePicker` views inside this view show and edit the seconds beside
    /// the hour and the minute, as `NSDatePicker.ElementFlags.hourMinuteSecond`. SwiftUI's
    /// `DatePickerComponents.hourMinuteAndSecond` does not exist on macOS, so this takes its
    /// place. A picker that shows no time shows no seconds.
    public func macDatePickerSeconds(_ isShown: Bool = true) -> some View {
        macDatePickerExtension { $0.showsSeconds = isShown }
    }

    /// Sets how the text styles of the `MacDatePicker` views inside this view write the date, as
    /// `MacDatePickerControl.fieldFormat`. `nil` gives the default layout.
    public func macDatePickerFieldFormat(_ format: MacDatePickerFieldFormat?) -> some View {
        macDatePickerExtension { $0.fieldFormat = format }
    }

    /// Sets whether the text styles of the `MacDatePicker` views inside this view take Copy,
    /// Paste and Cut, as `MacDatePickerControl.allowsCopyAndPaste`. They do by default.
    public func macDatePickerCopyAndPaste(_ isAllowed: Bool = true) -> some View {
        macDatePickerExtension { $0.allowsCopyAndPaste = isAllowed }
    }

    /// Sets whether each change the person makes in the `MacDatePicker` views inside this view
    /// can be undone and redone, as `MacDatePickerControl.allowsUndo`. Off by default.
    public func macDatePickerUndo(_ isAllowed: Bool = true) -> some View {
        macDatePickerExtension { $0.allowsUndo = isAllowed }
    }

    /// Sets the step between the minutes of the `MacDatePicker` views inside this view, as
    /// `UIDatePicker.minuteInterval`: a divisor of 60 from 1 to 30. Any other value is ignored.
    /// - Parameters:
    ///   - minutes: The step in minutes. 1, the default of the control, shows every minute.
    ///   - rounds: Whether the selection reads rounded down to the interval, as
    ///     `UIDatePicker.roundsToMinuteInterval`.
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

    /// Binds the selected segment of the field of the `MacDatePicker` views inside this view, as
    /// `MacDatePickerControl.selectedElement`: a value set here selects that segment, and the
    /// binding is written when the person selects another one. A segment the field does not
    /// show, and `nil`, select nothing. With `focused(_:)` a form opens ready to type a segment.
    public func macDatePickerSelectedElement(_ element: Binding<MacDatePickerElement?>) -> some View {
        macDatePickerExtension { $0.selectedElement = element }
    }

    /// Binds the month that the graphical style of the `MacDatePicker` views inside this view
    /// shows, as `MacDatePickerControl.visibleDateComponents` and `UICalendarView`'s: a month set
    /// here is shown, the nearest allowed one when it lies outside the range, and the binding is
    /// written with the era, year and month when the person shows another month, or when a
    /// selection the app sets shows another month, after that update. Components with no year and
    /// month leave the month to the selection.
    public func macDatePickerVisibleDateComponents(_ components: Binding<DateComponents>) -> some View {
        macDatePickerExtension { $0.visibleDateComponents = components }
    }

    /// Lets a click on the month title of the pickers inside this view open the menu of months
    /// and years, as `MacDatePickerControl.allowsMonthYearJump`.
    public func macDatePickerMonthYearJump(_ isAllowed: Bool = true) -> some View {
        macDatePickerExtension { $0.allowsMonthYearJump = isAllowed }
    }

    /// Lets a click on the selected day of an optional date in the pickers inside this view clear
    /// the date, as `MacDatePickerControl.allowsDeselectingDate`. Off by default.
    public func macDatePickerDateDeselection(_ isAllowed: Bool = true) -> some View {
        macDatePickerExtension { $0.allowsDeselectingDate = isAllowed }
    }
}

/// The AppKit colour of a SwiftUI colour, which the control draws with.
private func appKitColor(_ color: Color) -> NSColor { .init(color) }
