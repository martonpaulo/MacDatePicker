import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

@Suite struct GraphicalPickerViewTests {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private static func date(_ day: Int, hour: Int = 10, minute: Int = 9) -> Date {
        let parts = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
        return calendar.date(from: parts) ?? .distantPast
    }

    private static func view(date: Bool = true, time: Bool = true, range: Bool = false) -> GraphicalPickerView {
        GraphicalPickerView(
            model: GraphicalPickerView.Model(
                date: Self.date(17), showsDate: date, showsTime: time, selectsRange: range,
                today: Self.date(8), calendar: calendar, locale: Locale(identifier: "en_US")))
    }

    @Test func eachCombinationOfPartsHasItsSize() {
        #expect(Self.view(time: false).intrinsicContentSize == CGSize(width: 234, height: 256))
        #expect(Self.view(date: false).intrinsicContentSize == CGSize(width: 180, height: 180))
        #expect(Self.view().intrinsicContentSize == CGSize(width: 459, height: 256))
    }

    @Test func onTheSharedSurfaceOnlyTheControlDrawsAnOutline() {
        let both = Self.view()
        let monthOnly = Self.view(time: false)

        #expect(!both.monthView.isBezeled && !both.clockView.isBezeled)
        #expect(monthOnly.monthView.isBezeled && monthOnly.clockView.isHidden)
    }

    @Test func aDayPickedInTheMonthKeepsTheTimeOfTheClock() {
        let view = Self.view()
        var changes: [Date] = []
        view.onChange = { date, _ in changes.append(date) }

        view.monthView.moveRight(nil)
        view.clockView.moveUp(nil)

        #expect(changes == [Self.date(18), Self.date(18, minute: 10)])
        #expect(view.clockView.model.date == Self.date(18, minute: 10))
        #expect(view.monthView.model.selection?.lowerBound == Self.date(18, minute: 10))
    }

    @Test func aRangeIsToldAsItsStartAndItsLength() {
        let view = Self.view(time: false, range: true)
        var lengths: [TimeInterval] = []
        view.onChange = { _, length in lengths.append(length) }

        view.monthView.moveRightAndModifySelection(nil)

        #expect(lengths == [86400])
        #expect(view.model.timeInterval == 86400)
    }

    @Test func aDateSetFromOutsideShowsItsMonth() {
        let view = Self.view()
        let march = Self.calendar.date(from: DateComponents(year: 2027, month: 3, day: 5)) ?? .distantPast

        view.model.date = march

        #expect(view.monthView.grid.title == "Mar 2027")
    }

    @Test func aDisabledControlDimsOnceAndStopsItsParts() {
        let view = Self.view()
        view.isEnabled = false

        #expect(view.alphaValue == 0.45)
        #expect(view.monthView.alphaValue == 1 && view.clockView.alphaValue == 1)
        #expect(!view.monthView.isEnabled && !view.clockView.isEnabled)
    }

    @Test func theSharedSurfaceDrawsBothParts() throws {
        let view = Self.view()
        view.layoutSubtreeIfNeeded()
        let bitmap = try Offscreen.picture(of: view)
        let divider = view.dividerRect
        let line = try #require(bitmap.colorAt(x: Int(divider.minX), y: Int(divider.midY)))
        let beside = try #require(bitmap.colorAt(x: Int(divider.minX) + 6, y: Int(divider.midY)))

        #expect(line != beside)

        if let folder = ProcessInfo.processInfo.environment["MDP_SNAPSHOT_DIR"] {
            let url = URL(fileURLWithPath: folder).appendingPathComponent("graphical.png")
            try bitmap.representation(using: .png, properties: [:])?.write(to: url)
        }
    }

    /// A step of a hand draws the month again only when its days changed, and another day at the
    /// same time draws the clock again only when its face changed (#61).
    @Test func aChangeRedrawsOnlyThePartWhosePictureChanged() {
        let view = Self.view()
        let window = Offscreen.window(holding: view)
        window.appearance = NSAppearance(named: .aqua)
        func drawn() {
            // The appearance of the window reaches the views lazily and asks them to draw again,
            // so it is settled before the flags are cleared.
            _ = view.monthView.effectiveAppearance
            _ = view.clockView.effectiveAppearance
            view.layoutSubtreeIfNeeded()
            _ = view.monthView.accessibilityChildren()
            view.monthView.needsDisplay = false
            view.clockView.needsDisplay = false
        }

        drawn()
        view.model.date = Self.date(17, minute: 10)
        #expect(!view.monthView.accessibilityIsStale)
        #expect(!view.monthView.needsDisplay)
        #expect(view.clockView.needsDisplay)

        drawn()
        view.model.date = Self.date(18, minute: 10)
        #expect(view.monthView.accessibilityIsStale)
        #expect(view.monthView.needsDisplay)
        #expect(!view.clockView.needsDisplay)
    }
}
