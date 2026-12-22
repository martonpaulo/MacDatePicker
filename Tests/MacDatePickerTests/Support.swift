import AppKit
import MacDatePickerKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// Counts the actions a control sends and the dates its delegate is asked about.
final class ActionReceiver: NSObject, MacDatePickerDelegate {
    var actions = 0
    var replacement: Date?
    var proposals: [Date] = []

    @objc func changed(_ sender: Any?) { actions += 1 }

    func datePicker(
        _ datePicker: MacDatePickerControl,
        validateProposedDateValue proposedDateValue: inout Date,
        timeInterval proposedTimeInterval: inout TimeInterval
    ) {
        proposals.append(proposedDateValue)
        if let replacement { proposedDateValue = replacement }
    }

    /// Makes the receiver the target and the delegate of a control.
    func listen(to control: MacDatePickerControl) {
        // A control sends its action through the application object, which a test must create.
        _ = NSApplication.shared
        control.delegate = self
        control.target = self
        control.action = #selector(changed(_:))
    }
}

/// Records the notifications a view posts for assistive technology, in place of posting them.
final class PostedNotifications {
    var posted: [NSAccessibility.Notification] = []

    init(listeningTo view: PickerPartView) {
        view.notificationPoster = { [weak self] _, notification in self?.posted.append(notification) }
    }
}

/// Stands in for time: it keeps the work a view schedules, and a test runs it when it chooses.
final class ManualScheduler {
    private struct Scheduled {
        let id: Int
        let delay: TimeInterval
        let interval: TimeInterval?
        let work: @MainActor () -> Void
    }

    private var scheduled: [Scheduled] = []
    private var count = 0

    var scheduler: PickerScheduler {
        PickerScheduler { [self] delay, interval, work in
            count += 1
            let id = count
            scheduled.append(Scheduled(id: id, delay: delay, interval: interval, work: work))
            return { self.scheduled.removeAll { $0.id == id } }
        }
    }

    /// The delays of the work that waits.
    var delays: [TimeInterval] { scheduled.map(\.delay) }
    var isRepeating: Bool { scheduled.contains { $0.interval != nil } }

    /// Lets the time of everything that waits pass once.
    func fire() {
        let due = scheduled
        scheduled.removeAll { $0.interval == nil }
        for item in due { item.work() }
    }
}

/// A window that reports the pixels in a point a test gives it, whatever the Mac's screen has.
/// The native field and ours both place their text on the pixels of their window, and a window
/// that is never shown takes the scale of the main screen, which differs between two Macs and
/// changes on one Mac with its display mode ([#145](https://github.com/martonpaulo/MacDatePicker/issues/145)).
final class ScaledWindow: NSWindow {
    var scale: CGFloat = 1

    override var backingScaleFactor: CGFloat { scale }
}

enum Offscreen {
    /// A window that holds a view and is never shown, so the view can have the keyboard focus.
    static func window(holding view: NSView) -> NSWindow {
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 400, height: 200), styleMask: [.titled], backing: .buffered,
            defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(view)
        return window
    }

    /// A window that holds a view, is never shown, and has `scale` pixels in a point.
    static func window(holding view: NSView, scale: CGFloat) -> NSWindow {
        let window = ScaledWindow(
            contentRect: CGRect(x: 0, y: 0, width: 400, height: 200), styleMask: [.titled], backing: .buffered,
            defer: true)
        window.scale = scale
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(view)
        return window
    }

    /// Orders a window in, as an app's click needs, where no person sees it: transparent and
    /// beyond every screen's frame. A test never orders a window onto a screen (#84). The window
    /// turns borderless, as AppKit moves a titled window back onto a screen when it orders it in.
    static func orderInvisibly(_ window: NSWindow) {
        let screens = NSScreen.screens.reduce(CGRect.zero) { $0.union($1.frame) }
        window.styleMask = [.borderless]
        window.alphaValue = 0
        window.setFrameOrigin(CGPoint(x: screens.maxX + 10_000, y: screens.maxY + 10_000))
        window.orderFrontRegardless()
    }

    /// Whether a person can see no part of the window: out, or transparent and off every screen.
    static func isInvisible(_ window: NSWindow) -> Bool {
        !window.isVisible
            || window.alphaValue == 0
                && NSScreen.screens.allSatisfy { !$0.frame.intersects(window.frame) }
    }

    /// A view drawn with one pixel for each point, whatever the scale of the Mac's screen, so a
    /// test reads a point of the view as the same pixel on a Retina screen and on a CI runner.
    static func picture(of view: NSView) throws -> NSBitmapImageRep {
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width), pixelsHigh: Int(view.bounds.height),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// The control a SwiftUI view makes, after one layout in a window that is never shown.
    static func control(hosting view: some View) throws -> MacDatePickerControl {
        try #require(controlIfAny(hosting: view))
    }

    /// The control a SwiftUI view makes, or `nil` when the view holds none.
    static func controlIfAny(hosting view: some View) -> MacDatePickerControl? {
        self.view(of: MacDatePickerControl.self, hostingIfAny: view)
    }

    /// The first AppKit view of a type that SwiftUI made for a view: the native `NSDatePicker` of a
    /// `DatePicker`, for one.
    static func view<Found: NSView>(of type: Found.Type, hosting view: some View) throws -> Found {
        try #require(self.view(of: type, hostingIfAny: view))
    }

    private static func view<Found: NSView>(of type: Found.Type, hostingIfAny view: some View) -> Found? {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        _ = window(holding: host)
        host.layoutSubtreeIfNeeded()
        func find(in view: NSView) -> Found? {
            (view as? Found) ?? view.subviews.lazy.compactMap(find).first
        }
        return find(in: host)
    }
}

/// A picture of a view on the window's background, written only when `MDP_SNAPSHOT_DIR` names a
/// folder, for a person to look at. The picture is drawn in every run, and a view that draws no
/// pixel on the background fails the test, so a test that writes a snapshot asserts something in
/// the gate too ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
enum Snapshot {
    private static let margin: CGFloat = 12
    private static let scale = 3

    private static func bitmap(of size: CGSize, scale: Int) -> NSBitmapImageRep? {
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)
        bitmap?.size = size
        return bitmap
    }

    /// A view drawn in its own appearance on the window's background of an appearance, with a
    /// margin around it, at a scale. A test reads the pixels of the page.
    static func page(of view: NSView, on appearance: NSAppearance?, margin: CGFloat = 0, scale: Int)
        -> NSBitmapImageRep?
    {
        let size = view.bounds.insetBy(dx: -margin, dy: -margin).size
        guard let page = bitmap(of: size, scale: scale), let context = NSGraphicsContext(bitmapImageRep: page) else {
            return nil
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        appearance?.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            CGRect(origin: .zero, size: size).fill()
        }
        context.cgContext.translateBy(x: margin, y: margin)
        view.displayIgnoringOpacity(view.bounds, in: context)
        NSGraphicsContext.restoreGraphicsState()
        return page
    }

    /// Whether one pixel of the picture differs from its first one, which lies in the margin
    /// around the view and holds the window's background.
    static func drawsOnTheBackground(_ page: NSBitmapImageRep) -> Bool {
        guard let data = page.bitmapData else { return false }
        let samples = page.samplesPerPixel
        let background = Array(UnsafeBufferPointer(start: data, count: samples))
        for row in 0..<page.pixelsHigh {
            let line = UnsafeBufferPointer(start: data + row * page.bytesPerRow, count: page.pixelsWide * samples)
            for (index, sample) in line.enumerated() where sample != background[index % samples] {
                return true
            }
        }
        return false
    }

    /// The view stays where it is, so a view with the focus keeps it and is drawn with it.
    static func write(_ view: NSView, named name: String, dark: Bool = false) throws {
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let previous = view.appearance
        view.appearance = appearance
        defer { view.appearance = previous }
        view.layoutSubtreeIfNeeded()
        let drawn = try #require(
            page(of: view, on: appearance, margin: margin, scale: scale), "\(name) has no size to draw")
        #expect(drawsOnTheBackground(drawn), "\(name) draws no pixel on the window's background")
        guard let folder = ProcessInfo.processInfo.environment["MDP_SNAPSHOT_DIR"] else { return }
        let url = URL(fileURLWithPath: folder).appendingPathComponent("\(name).png")
        try drawn.representation(using: .png, properties: [:])?.write(to: url)
    }
}

/// A control in a text style with its receiver and its stand-in for time, at the instant the
/// native field was observed at: 17 December 2026, 15:30:20 UTC, Gregorian, `en_US`, with no
/// clock forced by the system setting. Today is that day too, so no picture holds the real today
/// ([#47](https://github.com/martonpaulo/MacDatePicker/issues/47)).
final class FieldHarness {
    let control = MacDatePickerControl(frame: .zero)
    let receiver = ActionReceiver()
    let time = ManualScheduler()
    let calendar: Calendar

    var field: DateFieldView { control.field }

    init(
        _ elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond],
        locale: String = "en_US",
        calendar identifier: Calendar.Identifier = .gregorian,
        forcedClock: DateFieldFormat.HourCycle? = nil
    ) {
        // The clock the Mac's own setting forces never reaches a test: each gives its own (#32).
        control.forcedClock = forcedClock
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = .gmt
        self.calendar = calendar
        control.calendar = calendar
        control.locale = Locale(identifier: locale)
        control.datePickerElements = elements
        let today = Self.date(2026, 12, 17, 15, 30, 20)
        control.now = { today }
        control.dateValue = today
        control.field.scheduler = time.scheduler
        control.stepper.scheduler = time.scheduler
        control.sizeToFit()
        control.layoutSubtreeIfNeeded()
        receiver.listen(to: control)
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 15, _ minute: Int = 30, _ second: Int = 20)
        -> Date
    {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return calendar.date(from: parts) ?? .distantPast
    }

    /// Sets a date in code and forgets what the receiver counted so far.
    func start(at date: Date) {
        control.dateValue = date
        reset()
    }

    func reset() {
        receiver.actions = 0
        receiver.proposals = []
    }

    /// The text of the field as it is drawn, with the digits that wait.
    var text: String { field.source.segments.map(field.text(of:)).joined() }

    func text(of part: DateFieldPart) -> String? {
        field.source.segments.first { $0.field == part }.map(field.text(of:))
    }

    @discardableResult
    func press(_ keys: DateFieldKey...) -> Bool {
        var handled = true
        for key in keys { handled = field.handle(key) }
        return handled
    }

    func type(_ text: String, into part: DateFieldPart? = nil) {
        if let part { field.select(part) }
        for character in text { _ = field.handle(.character(character)) }
    }
}

/// Stands after a control in the responder chain and counts the keys nobody handled.
final class KeySpy: NSView {
    var keys = 0

    override func keyDown(with event: NSEvent) { keys += 1 }
}

/// The events of a person, made for a view in a window that is never shown.
enum Keys {
    typealias Key = (characters: String, code: UInt16)

    static let returnKey: Key = ("\r", 36)
    static let escapeKey: Key = ("\u{1B}", 53)
    static let spaceKey: Key = (" ", 49)

    static func down(_ key: Key) throws -> NSEvent {
        try #require(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                characters: key.characters, charactersIgnoringModifiers: key.characters, isARepeat: false,
                keyCode: key.code))
    }

    static func mouse(_ type: NSEvent.EventType, at point: CGPoint, in view: NSView) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: type, location: view.convert(point, to: nil), modifierFlags: [], timestamp: 0,
                windowNumber: view.window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: 1,
                pressure: 1))
    }

    /// Puts a harness's control in a window that is never shown, before a spy, with the focus.
    static func inWindow(_ harness: FieldHarness) -> (NSWindow, KeySpy) {
        let spy = KeySpy(frame: CGRect(x: 0, y: 0, width: 400, height: 200))
        spy.addSubview(harness.control)
        let window = Offscreen.window(holding: spy)
        window.makeFirstResponder(harness.control)
        return (window, spy)
    }
}

extension DateFieldView {
    /// The date rule of the source the control gave the field, for a test that reads the date's
    /// segments. The field receives its source and keeps no rule of its own (#65).
    var segments: DateFieldSegments {
        guard let date = source as? DateFieldSource else { preconditionFailure("the field shows no date") }
        return date.rule
    }
}
