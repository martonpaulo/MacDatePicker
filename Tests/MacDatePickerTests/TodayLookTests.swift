import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Today is a light circle of the tint behind a number in the text colour, as `UICalendarView`
/// draws it, and the number keeps 4.5:1 against that circle with any tint. The selected day is a
/// filled circle of the tint, today too (#105). Every check reads the drawn pixels.
@Suite struct TodayLookTests {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private static func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12)) ?? .distantPast
    }

    /// The smallest contrast of text the interface standard accepts (WCAG 2.2, 1.4.3).
    private static let textContrast = 4.5
    private static let today = date(8)

    private static func view(selected: Date, tint: NSColor, dark: Bool) -> MonthView {
        let view = MonthView(
            model: MonthView.Model(
                displayedMonth: today, selection: selected...selected, today: today, allowed: nil,
                calendar: calendar, locale: Locale(identifier: "en_US")))
        view.tint = tint
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        return view
    }

    /// A drawn pixel, as its red, green and blue components.
    private struct Pixel {
        let red: Double
        let green: Double
        let blue: Double

        init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        init(_ color: NSColor) {
            self.init(
                red: Double(color.redComponent), green: Double(color.greenComponent),
                blue: Double(color.blueComponent))
        }

        /// The relative luminance of WCAG 2.2.
        var luminance: Double {
            func linear(_ value: Double) -> Double {
                value <= 0.040_45 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }

        func contrast(with other: Pixel) -> Double {
            let (light, dark) = (max(luminance, other.luminance), min(luminance, other.luminance))
            return (light + 0.05) / (dark + 0.05)
        }

        func distance(to other: Pixel) -> Double {
            max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
        }
    }

    /// The view drawn in its own appearance, and a reader of its pixels by point.
    private struct Picture {
        let bitmap: NSBitmapImageRep

        init(of view: MonthView) throws {
            var drawn: NSBitmapImageRep?
            view.effectiveAppearance.performAsCurrentDrawingAppearance { drawn = try? Offscreen.picture(of: view) }
            bitmap = try #require(drawn)
        }

        func pixel(_ x: CGFloat, _ y: CGFloat) throws -> Pixel {
            let color = try #require(bitmap.colorAt(x: Int(x), y: Int(y))?.usingColorSpace(.deviceRGB))
            return Pixel(color)
        }
    }

    private static func resolved(_ color: NSColor, in view: NSView) throws -> Pixel {
        var resolved: NSColor?
        view.effectiveAppearance.performAsCurrentDrawingAppearance { resolved = color.usingColorSpace(.deviceRGB) }
        return Pixel(try #require(resolved))
    }

    private static let tints: [(name: String, color: NSColor)] = [("blue", .systemBlue), ("orange", .systemOrange)]

    @Test(arguments: [false, true], [0, 1])
    func todayIsATintCircleBehindAReadableNumber(dark: Bool, tintIndex: Int) throws {
        let tint = Self.tints[tintIndex]
        let view = Self.view(selected: Self.date(17), tint: tint.color, dark: dark)
        let index = try #require(view.grid.days.firstIndex { $0.isToday })
        let picture = try Picture(of: view)
        let mark = view.markRect(at: index)
        let cell = view.dayRect(at: index)
        // Left of the digits, inside the circle; and a corner of the day's square, outside it.
        let circle = try picture.pixel(mark.minX + 3, mark.midY)
        let surface = try picture.pixel(cell.minX + 1, cell.minY + 1)
        let color = try Self.resolved(tint.color, in: view)
        let strength = Double(PickerPrimitive.Opacity.todayCircle)
        let expected = Pixel(
            red: surface.red + (color.red - surface.red) * strength,
            green: surface.green + (color.green - surface.green) * strength,
            blue: surface.blue + (color.blue - surface.blue) * strength)

        #expect(circle.distance(to: surface) > 0.03, "No circle behind today: \(circle) on \(surface)")
        #expect(circle.distance(to: expected) < 0.04, "Today's circle is not the tint: \(circle), \(expected)")

        // The pixel of the number that stands out most from the circle, inside the circle.
        let digits = mark.insetBy(dx: 6, dy: 6)
        var best = 1.0
        for y in Int(digits.minY)..<Int(digits.maxY) {
            for x in Int(digits.minX)..<Int(digits.maxX) {
                best = max(best, try picture.pixel(CGFloat(x), CGFloat(y)).contrast(with: circle))
            }
        }
        #expect(best >= Self.textContrast, "Today's number reads \(best):1 with the \(tint.name) tint")

        try Snapshot.write(view, named: "today-\(tint.name)\(dark ? "-dark" : "")", dark: dark)
    }

    @Test(arguments: [false, true])
    func todaySelectedIsAFilledTintCircle(dark: Bool) throws {
        let view = Self.view(selected: Self.today, tint: .systemOrange, dark: dark)
        let index = try #require(view.grid.days.firstIndex { $0.isToday })
        let picture = try Picture(of: view)
        let mark = view.markRect(at: index)
        let circle = try picture.pixel(mark.minX + 3, mark.midY)
        let tint = try Self.resolved(.systemOrange, in: view)

        #expect(circle.distance(to: tint) < 0.1, "The selected today is not filled with the tint: \(circle)")
    }

    @Test func anotherSelectedDayIsAFilledTintCircle() throws {
        let view = Self.view(selected: Self.date(17), tint: .systemOrange, dark: false)
        let index = try #require(view.grid.days.firstIndex { $0.rangePosition == .single })
        let picture = try Picture(of: view)
        let mark = view.markRect(at: index)
        let tint = try Self.resolved(.systemOrange, in: view)

        #expect(try picture.pixel(mark.minX + 3, mark.midY).distance(to: tint) < 0.1)
    }
}
