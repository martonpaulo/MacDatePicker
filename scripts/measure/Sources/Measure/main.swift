import AppKit
import MacDatePicker

// Measures MacDatePicker against the native NSDatePicker through public API only, as an app sees
// them, and prints one JSON part for scripts/measurements.py on standard output:
//
//   Measure speed | extensions | targets | accessibility
//
// Every case sets the same calendar, locale, time zone, elements and date on both controls.

/// The settings both controls share in every case.
enum Sample {
    static let rounds = 300
    static let secondsPerDay: TimeInterval = 86_400
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
    static let locale = Locale(identifier: "en_US")
    static let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 10)) ?? .distantPast
    static let elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond]
    static let styles: [(name: String, style: NSDatePicker.Style)] = [
        ("graphical", .clockAndCalendar), ("text field", .textFieldAndStepper),
    ]
    /// Windows that keep the measured views on screen coordinates for their accessibility frames.
    static var windows: [NSWindow] = []

    static func date(_ round: Int) -> Date { start.addingTimeInterval(Double(round) * secondsPerDay) }
}

enum MeasureError: Error, CustomStringConvertible {
    case noBitmap(String)
    case usage

    var description: String {
        switch self {
        case .noBitmap(let name): "no bitmap to draw \(name) into"
        case .usage: "usage: Measure speed | extensions | targets | accessibility"
        }
    }
}

// MARK: - Views

func hosted<View: NSView>(_ view: View) -> View {
    let window = NSWindow(
        contentRect: NSRect(origin: .zero, size: view.frame.size), styleMask: [.borderless], backing: .buffered,
        defer: false)
    window.contentView = view
    view.layoutSubtreeIfNeeded()
    Sample.windows.append(window)
    return view
}

func nativePicker(_ style: NSDatePicker.Style) -> NSDatePicker {
    let picker = NSDatePicker(frame: .zero)
    picker.datePickerStyle = style
    picker.datePickerElements = Sample.elements
    picker.calendar = Sample.calendar
    picker.locale = Sample.locale
    picker.timeZone = Sample.calendar.timeZone
    picker.dateValue = Sample.start
    picker.sizeToFit()
    return hosted(picker)
}

func ourPicker(
    _ style: NSDatePicker.Style, configure: @MainActor (MacDatePickerControl) -> Void = { _ in }
) -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = style
    picker.datePickerElements = Sample.elements
    picker.calendar = Sample.calendar
    picker.locale = Sample.locale
    picker.timeZone = Sample.calendar.timeZone
    picker.dateValue = Sample.start
    configure(picker)
    picker.frame.size = picker.fittingSize
    return hosted(picker)
}

// MARK: - Speed

/// The mean time of one change and its redraw, in nanoseconds.
func meanNanoseconds(of view: NSView, name: String, change: (Int) -> Void) throws -> Double {
    guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw MeasureError.noBitmap(name) }
    let elapsed = ContinuousClock().measure {
        for round in 0..<Sample.rounds {
            change(round)
            view.cacheDisplay(in: view.bounds, to: bitmap)
        }
    }
    let mean = (elapsed / Sample.rounds).components
    return Double(mean.seconds) * 1e9 + Double(mean.attoseconds) / 1e9
}

struct SpeedCase: Encodable {
    let name: String
    let style: String
    let oursNs: Double
    let nativeNs: Double
}

func nativeSpeed(_ style: (name: String, style: NSDatePicker.Style)) throws -> Double {
    let native = nativePicker(style.style)
    return try meanNanoseconds(of: native, name: "native \(style.name)") { native.dateValue = Sample.date($0) }
}

func speed() throws -> [SpeedCase] {
    try Sample.styles.map { style in
        let ours = ourPicker(style.style)
        return SpeedCase(
            name: "a new date, redrawn", style: style.name,
            oursNs: try meanNanoseconds(of: ours, name: style.name) { ours.dateValue = Sample.date($0) },
            nativeNs: try nativeSpeed(style))
    }
}

/// One extension turned on, with the change that moves its own value.
struct Extension {
    let name: String
    let style: (name: String, style: NSDatePicker.Style)
    let configure: @MainActor (MacDatePickerControl) -> Void
    var change: @MainActor (MacDatePickerControl, Int) -> Void = { picker, round in picker.dateValue = Sample.date(round) }
}

let graphical = Sample.styles[0]
let textField = Sample.styles[1]

let extensions: [Extension] = [
    Extension(name: "minuteInterval", style: graphical) { $0.minuteInterval = 5 },
    Extension(name: "canSelectDate", style: graphical) { picker in picker.canSelectDate = { _ in true } },
    Extension(name: "dayMark", style: graphical) { picker in picker.dayMark = { _ in .dot() } },
    Extension(name: "allowsMonthYearJump", style: graphical) { $0.allowsMonthYearJump = true },
    Extension(
        name: "selectionKind: optionalDate", style: graphical, configure: { $0.selectionKind = .optionalDate },
        change: { picker, round in picker.selectedDate = Sample.date(round) }),
    Extension(
        name: "selectionKind: multipleDates", style: graphical, configure: { $0.selectionKind = .multipleDates },
        change: { picker, round in
            picker.selectedDates = [Sample.calendar.dateComponents([.year, .month, .day], from: Sample.date(round))]
        }),
    Extension(
        name: "selectionKind: weekOfYear", style: graphical, configure: { $0.selectionKind = .weekOfYear },
        change: { picker, round in
            picker.selectedWeekOfYear = Sample.calendar.dateComponents(
                [.yearForWeekOfYear, .weekOfYear], from: Sample.date(round * 7))
        }),
    Extension(name: "fieldFormat", style: textField) {
        $0.fieldFormat = MacDatePickerFieldFormat(leadingZeros: true, weekday: .abbreviated)
    },
    Extension(
        name: "selectionKind: optionalDate", style: textField, configure: { $0.selectionKind = .optionalDate },
        change: { picker, round in picker.selectedDate = Sample.date(round) }),
]

func extensionSpeeds() throws -> [SpeedCase] {
    var natives: [String: Double] = [:]
    return try extensions.map { item in
        let ours = ourPicker(item.style.style, configure: item.configure)
        let native = try natives[item.style.name] ?? nativeSpeed(item.style)
        natives[item.style.name] = native
        return SpeedCase(
            name: item.name, style: item.style.name,
            oursNs: try meanNanoseconds(of: ours, name: item.name) { item.change(ours, $0) }, nativeNs: native)
    }
}

// MARK: - Accessibility

/// Every accessibility element under a view, the view itself excluded.
func descendants(of view: NSView) -> [NSAccessibilityProtocol] {
    var found: [NSAccessibilityProtocol] = []
    var queue: [NSAccessibilityProtocol] = [view]
    while !queue.isEmpty {
        let element = queue.removeFirst()
        let children = (element.accessibilityChildren?() ?? nil)?.compactMap { $0 as? NSAccessibilityProtocol } ?? []
        found += children
        queue += children
    }
    return found
}

struct ElementCount: Encodable {
    let style: String
    let ours: Int
    let native: Int
}

func accessibility() -> [ElementCount] {
    Sample.styles.map { style in
        ElementCount(
            style: style.name, ours: descendants(of: ourPicker(style.style)).count,
            native: descendants(of: nativePicker(style.style)).count)
    }
}

/// The controls a pointer acts on, and the smallest of them.
struct Targets: Encodable {
    let count: Int
    let minWidth: Double?
    let minHeight: Double?

    static let roles: Set<NSAccessibility.Role> = [.button, .incrementor, .popUpButton, .checkBox, .radioButton]

    init(_ view: NSView) {
        let sizes = descendants(of: view).compactMap { element -> NSSize? in
            guard let role = element.accessibilityRole?() ?? nil, Self.roles.contains(role) else { return nil }
            return element.accessibilityFrame?().size
        }
        count = sizes.count
        minWidth = sizes.map { Double($0.width) }.min()
        minHeight = sizes.map { Double($0.height) }.min()
    }
}

struct HitTargets: Encodable {
    let style: String
    let ours: Targets
    let native: Targets
}

func hitTargets() -> [HitTargets] {
    Sample.styles.map { style in
        HitTargets(style: style.name, ours: Targets(ourPicker(style.style)), native: Targets(nativePicker(style.style)))
    }
}

// MARK: - Output

func write(_ part: some Encodable) throws {
    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write(try encoder.encode(part))
    FileHandle.standardOutput.write(Data("\n".utf8))
}

_ = NSApplication.shared
do {
    switch CommandLine.arguments.dropFirst().first {
    case "speed": try write(["speed": try speed()])
    case "extensions": try write(["extensions": try extensionSpeeds()])
    case "targets": try write(["hit_targets": hitTargets()])
    case "accessibility": try write(["accessibility": accessibility()])
    default: throw MeasureError.usage
    }
} catch {
    FileHandle.standardError.write(Data("measure: \(error)\n".utf8))
    exit(1)
}
