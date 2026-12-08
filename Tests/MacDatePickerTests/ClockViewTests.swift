import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

@Suite struct ClockViewTests {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private static func date(hour: Int, minute: Int, second: Int = 0) -> Date {
        let parts = DateComponents(year: 2026, month: 12, day: 17, hour: hour, minute: minute, second: second)
        return calendar.date(from: parts) ?? .distantPast
    }

    private static func view(
        _ date: Date = date(hour: 15, minute: 30),
        seconds: Bool = false,
        allowed: ClosedRange<Date>? = nil
    ) -> ClockView {
        ClockView(
            model: ClockView.Model(
                date: date, showsSeconds: seconds, allowed: allowed, calendar: calendar,
                locale: Locale(identifier: "en_US")))
    }

    @Test func theClockHasTheSizeOfTheComparisonSheet() {
        #expect(Self.view().intrinsicContentSize == CGSize(width: 180, height: 180))
    }

    @Test func anAngleAndItsPointAgree() {
        let view = Self.view()

        #expect(abs(view.angle(of: view.point(atAngle: 90, distance: 50)) - 90) < 0.001)
        #expect(abs(view.angle(of: view.point(atAngle: 270, distance: 50)) - 270) < 0.001)
    }

    @Test func aPressTakesTheHandUnderItAndNothingOnTheEmptyFace() {
        // At 15:30 the minute hand points at six and the hour hand between three and four.
        let view = Self.view()

        #expect(view.hand(at: view.point(atAngle: 180, distance: 55)) == .minute)
        #expect(view.hand(at: view.point(atAngle: 105, distance: 30)) == .hour)
        #expect(view.hand(at: view.point(atAngle: 300, distance: 50)) == nil)
    }

    @Test func draggingTheMinuteHandKeepsTheHour() {
        let view = Self.view()
        view.activeHand = .minute

        view.moveActiveHand(to: view.point(atAngle: 90, distance: 70))

        #expect(view.model.date == Self.date(hour: 15, minute: 15))
    }

    @Test func draggingTheHourHandKeepsTheMinutesAndTheAfternoon() {
        let view = Self.view()
        view.activeHand = .hour

        view.moveActiveHand(to: view.point(atAngle: 270, distance: 30))

        #expect(view.model.date == Self.date(hour: 21, minute: 30))
    }

    @Test func theArrowKeysStepTheActiveHandAndCarry() {
        let view = Self.view(Self.date(hour: 15, minute: 59))
        var changes: [Date] = []
        view.onChange = { changes.append($0) }

        view.moveUp(nil)
        view.moveLeft(nil)
        view.moveDown(nil)

        #expect(changes == [Self.date(hour: 16, minute: 0), Self.date(hour: 15, minute: 0)])
    }

    @Test func theDayPeriodTogglesBetweenMorningAndAfternoon() {
        let view = Self.view()

        view.toggleDayPeriod()
        #expect(view.model.date == Self.date(hour: 3, minute: 30))
        view.toggleDayPeriod()
        #expect(view.model.date == Self.date(hour: 15, minute: 30))
    }

    @Test func aTimeOutsideTheAllowedDatesIsRefused() {
        let now = Self.date(hour: 15, minute: 30)
        let view = Self.view(now, allowed: now...Self.date(hour: 15, minute: 40))

        view.moveDown(nil)

        #expect(view.model.date == now)
    }

    @Test func aDisabledClockDoesNotChange() {
        let view = Self.view()
        view.isEnabled = false

        view.moveUp(nil)
        view.toggleDayPeriod()

        #expect(view.model.date == Self.date(hour: 15, minute: 30))
        #expect(view.alphaValue == 0.45)
    }

    @Test func theClockTellsItsTimeToAssistiveTechnology() {
        let view = Self.view()

        #expect(view.accessibilityRole() == .incrementor)
        #expect(view.accessibilityValue() as? String == "3:30\u{202F}PM")
        #expect(view.accessibilityPerformIncrement())
        #expect(view.accessibilityValue() as? String == "3:31\u{202F}PM")
    }

    @Test func theClockDrawsItsHands() throws {
        let view = Self.view(Self.date(hour: 10, minute: 9, second: 36), seconds: true)
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        // The hub at the centre is in the accent colour.
        let hub = try #require(bitmap.colorAt(x: 90, y: 90)?.usingColorSpace(.deviceRGB))
        let accent = try #require(NSColor.controlAccentColor.usingColorSpace(.deviceRGB))

        #expect(abs(hub.blueComponent - accent.blueComponent) < 0.1)

        if let folder = ProcessInfo.processInfo.environment["MDP_SNAPSHOT_DIR"] {
            let url = URL(fileURLWithPath: folder).appendingPathComponent("clock.png")
            try bitmap.representation(using: .png, properties: [:])?.write(to: url)
        }
    }
}
