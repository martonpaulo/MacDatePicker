import MacDatePicker

/// Every word the demo shows that is its own. The pickers hold no word: theirs come from
/// Foundation, in the locale the Debug menu chooses.
enum DemoText {
    static let appName = "MacDatePickerDemo"
    static let windowTitle = "MacDatePicker beside the native control"

    enum Column {
        static let native = "Native"
        static let mac = "MacDatePicker"
        static let appKit = "AppKit"
        static let swiftUI = "SwiftUI"
        /// Stands where the native control has no such setting.
        static let noSuchSetting = "No such setting"
    }

    enum Section {
        static let styles = "Styles"
        static let selection = "Selection"
        static let calendar = "Calendar"
        static let field = "Field"
        static let look = "Look"
        static let containers = "Bindings and containers"
    }

    enum Row {
        static let field = "Field"
        static let stepperField = "Field with stepper"
        static let compact = "Compact, with the calendar overlay"
        static let graphical = "Graphical, with the clock"
        static let customStyle = "A style of the app's own"
        static let range = "Range of dates"
        static let limits = "Earliest and latest date"
        static let emptyValue = "Empty value"
        static let dateDeselection = "Click clears the date"
        static let multipleDates = "Multiple dates"
        static let week = "Week selection"
        static let minuteInterval = "Minute interval"
        static let unavailableDates = "Unavailable dates"
        static let dayMarks = "Day marks"
        static let monthYearJump = "Month and year jump"
        static let fieldFormat = "Field format"
        static let seconds = "Seconds"
        static let copyAndPaste = "Copy and paste"
        static let undo = "Undo"
        static let selectedElement = "Selected element by code"
        static let noBezel = "No bezel"
        static let border = "Border without bezel"
        static let background = "Background colour"
        static let textColor = "Text colour"
        static let tint = "Tint"
        static let duration = "Duration"
        static let bindings = "Bound model"
        static let table = "Inside a table row"
        static let menuItem = "Inside a menu item"
    }

    enum Note {
        static let compact = "Select a day, month or year segment to open the calendar. Escape closes it."
        static let emptyValue = "Delete clears the date. The overlay opens with no day marked."
        static let dateDeselection = "Click the selected day to clear the date, and click a day to pick it again."
        static let multipleDates = "Command-click adds or removes a day. Shift-click adds the days up to it."
        static let unavailableDates = "The days of the weekend cannot be selected."
        static let dayMarks = "A dot under the days of the weekend and a star under the first day of the month."
        static let monthYearJump = "Click the month title to open the menu of months and years."
        static let duration = "Hours, minutes and seconds with no date. A step carries and stops at 23:59:59."
        static let fieldFormat = "Leading zeros with a weekday, a 12-hour clock, a 24-hour clock, the year alone."
        static let copyAndPaste = "Use the Edit menu, the keys or the context menu. The second text is refused."
        static let undo = "Change the date, then press Command-Z to undo and Shift-Command-Z to redo."
        static let selectedElement =
            "A button selects the segment and gives the field the focus, when the field shows it."
        static let bindings = "The label reads the model. The button changes the model."
        static let table = "Click a row that is not selected, then select a row and read its field."
        static let menuItem = "Open the menu, then type or step in the field."
    }

    enum Control {
        static let pickerLabel = "Date"
        static let notADate = "not a date"
        static let addDay = "Add a day in the model"
        static let openMenu = "Open the menu"
        static let closeMenu = "Close"
        static let noElement = "No selected element"
        static let tableRows = ["First row", "Second row", "Third row"]
        static let elements: [(element: MacDatePickerElement, title: String)] = [
            (.day, "Day"), (.month, "Month"), (.year, "Year"), (.era, "Era"), (.hour, "Hour"), (.minute, "Minute"),
            (.dayPeriod, "AM or PM"),
        ]
    }

    enum Menu {
        static let quit = "Quit \(appName)"
        static let edit = "Edit"
        static let cut = "Cut"
        static let copy = "Copy"
        static let paste = "Paste"
        static let selectAll = "Select All"
        static let debug = "Debug"
        static let light = "Light Appearance"
        static let dark = "Dark Appearance"
        static let leftToRight = "Left to Right"
        static let rightToLeft = "Right to Left"
        static let window = "Window"
        static let minimize = "Minimize"
        static let zoom = "Zoom"
    }

    enum SelfCheck {
        static let wrote = "wrote"
        static let failed = "self-check failed:"
        static let passed = "self-check passed:"
        static let pictures = "pictures"
    }
}
