import AppKit
import MacDatePicker

// Measures MacDatePicker against the native NSDatePicker through public API only, as an app sees
// them, and prints one JSON part for scripts/measurements.py on standard output:
//
//   MacDatePickerMeasure speed | extensions | targets | accessibility
//
// Every case sets the same calendar, locale, time zone, elements and date on both controls.

/// The settings both controls share in every case.
enum Sample {
    static let rounds = 300
    /// The rounds are read again in this many blocks, to see how far the blocks disagree.
    static let blocks = 5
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
    /// The windows of the views whose accessibility elements are read: an element reaches its
    /// parent and its frame through the window. The speed cases use no window, as `make speed`.
    static var windows: [NSWindow] = []

    static func date(_ round: Int) -> Date { start.addingTimeInterval(Double(round) * secondsPerDay) }
}

enum MeasureError: Error, CustomStringConvertible {
    case noBitmap(String)
    case usage

    var description: String {
        switch self {
        case .noBitmap(let name): "no bitmap to draw \(name) into"
        case .usage: "usage: MacDatePickerMeasure speed | extensions | targets | accessibility"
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
    return picker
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
    return picker
}

// MARK: - Speed

/// A view with the change that one round makes in it and the bitmap it redraws into.
struct Timed {
    let view: NSView
    let bitmap: NSBitmapImageRep
    let change: (Int) -> Void

    init(_ view: NSView, name: String, change: @escaping (Int) -> Void) throws {
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw MeasureError.noBitmap(name)
        }
        self.view = view
        self.bitmap = bitmap
        self.change = change
    }

    /// The time of one change and its redraw, in nanoseconds.
    func nanoseconds(round: Int) -> Double {
        let elapsed = ContinuousClock().measure {
            change(round)
            view.cacheDisplay(in: view.bounds, to: bitmap)
        }.components
        return Double(elapsed.seconds) * 1e9 + Double(elapsed.attoseconds) / 1e9
    }
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
}

/// The median time of one change and its redraw in each of two views, in nanoseconds. The rounds
/// alternate between the views, so a busy moment of the Mac reaches both, and the median leaves
/// it out. A mean of one run after the other moved with whatever else the Mac was doing.
///
/// The spread says how far the measure repeats: the rounds are cut into blocks, each block gives
/// its own ratio of the two medians, and the spread is the distance from the lowest to the highest
/// of those ratios, as a part of the ratio of all the rounds.
func medianNanoseconds(ours: Timed, native: Timed) -> (ours: Double, native: Double, spread: Double) {
    var times: (ours: [Double], native: [Double]) = ([], [])
    for round in 0..<Sample.rounds {
        times.ours.append(ours.nanoseconds(round: round))
        times.native.append(native.nanoseconds(round: round))
    }
    let whole = (ours: median(times.ours), native: median(times.native))
    let size = Sample.rounds / Sample.blocks
    let ratios = (0..<Sample.blocks).map { block in
        let rounds = (block * size)..<((block + 1) * size)
        return median(Array(times.ours[rounds])) / median(Array(times.native[rounds]))
    }
    let spread = ((ratios.max() ?? 0) - (ratios.min() ?? 0)) / (whole.ours / whole.native)
    return (whole.ours, whole.native, spread)
}

struct SpeedCase: Encodable {
    let name: String
    let style: String
    let oursNs: Double
    let nativeNs: Double
    /// How far the blocks of rounds disagree on the ratio of the two times, as a part of it.
    let spread: Double

    /// One case: the change in MacDatePicker against a new date in the native control.
    init(
        name: String, style: (name: String, style: NSDatePicker.Style), ours: MacDatePickerControl,
        change: @escaping (Int) -> Void
    ) throws {
        let native = nativePicker(style.style)
        let times = medianNanoseconds(
            ours: try Timed(ours, name: name, change: change),
            native: try Timed(native, name: "native \(style.name)") { native.dateValue = Sample.date($0) })
        self.name = name
        self.style = style.name
        oursNs = times.ours
        nativeNs = times.native
        spread = times.spread
    }
}

func speed() throws -> [SpeedCase] {
    try Sample.styles.map { style in
        let ours = ourPicker(style.style)
        return try SpeedCase(name: "a new date, redrawn", style: style, ours: ours) {
            ours.dateValue = Sample.date($0)
        }
    }
}

/// One extension turned on, with the change that moves its own value.
struct Extension {
    let name: String
    let style: (name: String, style: NSDatePicker.Style)
    let configure: @MainActor (MacDatePickerControl) -> Void
    var change: @MainActor (MacDatePickerControl, Int) -> Void = { picker, round in
        picker.dateValue = Sample.date(round)
    }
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
    Extension(
        name: "selectionKind: duration", style: textField, configure: { $0.selectionKind = .duration },
        change: { picker, round in picker.duration = TimeInterval(round) }),
]

func extensionSpeeds() throws -> [SpeedCase] {
    try extensions.map { item in
        let ours = ourPicker(item.style.style, configure: item.configure)
        return try SpeedCase(name: item.name, style: item.style, ours: ours) { item.change(ours, $0) }
    }
}

// MARK: - Accessibility

/// Every accessibility element under a view, the view itself excluded.
func descendants(of view: NSView) -> [NSAccessibilityProtocol] {
    var found: [NSAccessibilityProtocol] = []
    var queue: [NSAccessibilityProtocol] = [view]
    while !queue.isEmpty {
        let element = queue.removeFirst()
        let children = (element.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityProtocol }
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
            style: style.name, ours: descendants(of: hosted(ourPicker(style.style))).count,
            native: descendants(of: hosted(nativePicker(style.style))).count)
    }
}

/// The controls a pointer acts on, and the smallest of those that report a size. The arrows of the
/// native calendar report an empty frame, so they count and have no size: `minWidth` and
/// `minHeight` are absent when no control reports one.
struct Targets: Encodable {
    let count: Int
    let minWidth: Double?
    let minHeight: Double?

    static let roles: Set<NSAccessibility.Role> = [.button, .incrementor, .popUpButton, .checkBox, .radioButton]

    init(_ view: NSView) {
        let frames = descendants(of: view).compactMap { element -> NSRect? in
            guard let role = element.accessibilityRole(), Self.roles.contains(role) else { return nil }
            return element.accessibilityFrame()
        }
        let sizes = frames.filter { !$0.isEmpty }.map(\.size)
        count = frames.count
        minWidth = sizes.map { Double($0.width) }.min()
        minHeight = sizes.map { Double($0.height) }.min()
    }
}

struct HitTargets: Encodable {
    let style: String
    let ours: Targets
    let native: Targets
}

/// Each style, then the graphical style with the month and year jump on: the one extension that
/// adds controls for a pointer, the two pop-up buttons of the title (#159). The native control
/// has no such jump, so that row reads it as it is.
func hitTargets() -> [HitTargets] {
    let styles = Sample.styles.map { style in
        HitTargets(
            style: style.name, ours: Targets(hosted(ourPicker(style.style))),
            native: Targets(hosted(nativePicker(style.style))))
    }
    let jump = HitTargets(
        style: "graphical, month and year jump",
        ours: Targets(hosted(ourPicker(.clockAndCalendar) { $0.allowsMonthYearJump = true })),
        native: Targets(hosted(nativePicker(.clockAndCalendar))))
    return styles + [jump]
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
