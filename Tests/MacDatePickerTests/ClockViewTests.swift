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

        #expect(view.accessibilityRole() == .group)
        #expect(view.accessibilityValue() as? String == "3:30\u{202F}PM")
    }

    /// The hour and the minute are each adjustable, and the half of the day is a button, as the
    /// wheels of the iOS time picker; each change is posted (#59).
    @Test func theClockOffersTheHourTheMinuteAndTheHalfOfTheDay() throws {
        let view = Self.view()
        view.frame.size = ClockMetrics.size
        let heard = PostedNotifications(listeningTo: view)
        let parts = try #require(view.accessibilityChildren() as? [NSAccessibilityElement])
        let values = { parts.map { $0.accessibilityValue() as? String } }

        #expect(parts.map { $0.accessibilityRole() } == [.incrementor, .incrementor, .button])
        #expect(parts.map { $0.accessibilityLabel() } == ["hour", "minute", "AM/PM"])
        #expect(values() == ["3", "30", "PM"])
        #expect(parts.allSatisfy { $0.accessibilityParent() as? ClockView === view })

        #expect(parts[0].accessibilityPerformIncrement())
        #expect(view.model.date == Self.date(hour: 16, minute: 30))
        #expect(parts[1].accessibilityPerformDecrement())
        #expect(view.model.date == Self.date(hour: 16, minute: 29))
        #expect(parts[2].accessibilityPerformPress())
        #expect(view.model.date == Self.date(hour: 4, minute: 29))
        #expect(values() == ["4", "29", "AM"])
        #expect(heard.posted == [.valueChanged, .valueChanged, .valueChanged])
    }

    /// With seconds shown, the seconds are an element of their own, named in Foundation's word,
    /// whose steps carry into the minute as a minute step carries into the hour (#168).
    @Test func theClockOffersTheSecondsWhenItShowsThem() throws {
        let view = Self.view(Self.date(hour: 15, minute: 30, second: 59), seconds: true)
        view.frame.size = ClockMetrics.size
        let parts = try #require(view.accessibilityChildren() as? [NSAccessibilityElement])

        #expect(parts.map { $0.accessibilityRole() } == [.incrementor, .incrementor, .incrementor, .button])
        #expect(parts.map { $0.accessibilityLabel() } == ["hour", "minute", "second", "AM/PM"])
        #expect(parts[2].accessibilityValue() as? String == "59")

        #expect(parts[2].accessibilityPerformIncrement())
        #expect(view.model.date == Self.date(hour: 15, minute: 31, second: 0))
        #expect(parts[2].accessibilityValue() as? String == "00")
        #expect(parts[2].accessibilityPerformDecrement())
        #expect(parts[2].accessibilityPerformDecrement())
        #expect(view.model.date == Self.date(hour: 15, minute: 30, second: 58))
    }

    @Test func theClockDrawsItsHands() throws {
        let view = Self.view(Self.date(hour: 10, minute: 9, second: 36), seconds: true)
        let bitmap = try Offscreen.picture(of: view)
        // The hub at the centre is in the accent colour.
        let hub = try #require(bitmap.colorAt(x: 90, y: 90)?.usingColorSpace(.deviceRGB))
        let accent = try #require(NSColor.controlAccentColor.usingColorSpace(.deviceRGB))
        // Every channel, so the check holds for any accent colour, an orange one too (#63).
        let apart = [
            hub.redComponent - accent.redComponent, hub.greenComponent - accent.greenComponent,
            hub.blueComponent - accent.blueComponent,
        ]

        #expect(apart.allSatisfy { abs($0) < 0.1 }, "\(hub) is not the accent \(accent)")

        if let folder = ProcessInfo.processInfo.environment["MDP_SNAPSHOT_DIR"] {
            let url = URL(fileURLWithPath: folder).appendingPathComponent("clock.png")
            try bitmap.representation(using: .png, properties: [:])?.write(to: url)
        }
    }

    /// The pixels that move from one second to the next are the hand of the seconds, in the system
    /// orange of each appearance, as Apple's Clock draws it (#94).
    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func theHandOfTheSecondsIsTheSystemOrange(appearance name: NSAppearance.Name) throws {
        let appearance = try #require(NSAppearance(named: name))
        func picture(second: Int) throws -> NSBitmapImageRep {
            let view = Self.view(Self.date(hour: 10, minute: 9, second: second), seconds: true)
            view.appearance = appearance
            return try Offscreen.picture(of: view)
        }
        let first = try picture(second: 36)
        let second = try picture(second: 37)
        var orange = NSColor.clear
        appearance.performAsCurrentDrawingAppearance {
            orange = NSColor.systemOrange.usingColorSpace(.deviceRGB) ?? .clear
        }

        var moved = 0
        var closest = CGFloat.infinity
        for y in 0..<first.pixelsHigh {
            for x in 0..<first.pixelsWide {
                guard let before = first.colorAt(x: x, y: y), let after = second.colorAt(x: x, y: y),
                    before != after, let pixel = after.usingColorSpace(.deviceRGB), pixel.alphaComponent == 1
                else { continue }
                moved += 1
                let distance =
                    abs(pixel.redComponent - orange.redComponent) + abs(pixel.greenComponent - orange.greenComponent)
                    + abs(pixel.blueComponent - orange.blueComponent)
                closest = min(closest, distance)
            }
        }

        #expect(moved > 0)
        // The hand's middle pixels are the colour itself; its edges blend with the face.
        #expect(closest < 0.05)
    }
}
