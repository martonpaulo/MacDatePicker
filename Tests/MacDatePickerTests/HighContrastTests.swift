import AppKit
import Testing

@testable import MacDatePicker

/// Under Increase Contrast the marks drawn with a fixed transparency get stronger: the band of a
/// range, a pressed part of the stepper and the disabled look (#96). An appearance made by its
/// name is never the high-contrast one, so each view is told to draw for Increase Contrast, and
/// the system setting is never changed.
@Suite struct HighContrastTests {
    nonisolated private static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua]

    /// The relative luminance of WCAG 2.
    private static func luminance(_ color: NSColor) -> CGFloat {
        let rgb = color.usingColorSpace(.sRGB) ?? color
        func linear(_ value: CGFloat) -> CGFloat {
            value <= 0.039_28 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent)
            + 0.0722 * linear(rgb.blueComponent)
    }

    private static func contrast(_ first: NSColor, _ second: NSColor) -> CGFloat {
        let one = luminance(first)
        let other = luminance(second)
        return (max(one, other) + 0.05) / (min(one, other) + 0.05)
    }

    private static func pixel(_ view: NSView, at point: CGPoint) throws -> NSColor {
        let picture = try Offscreen.picture(of: view)
        return try #require(picture.colorAt(x: Int(point.x), y: Int(point.y)))
    }

    /// A month with 8 to 12 December 2026 selected as a range.
    private static func month(_ appearance: NSAppearance.Name, high: Bool) -> MonthView {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        func day(_ number: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: number, hour: 12)) ?? .distantPast
        }
        let view = MonthView(
            model: MonthView.Model(
                displayedMonth: day(10), selection: day(8)...day(12), today: day(10), allowed: nil,
                calendar: calendar, locale: Locale(identifier: "en_US")))
        view.model.selectsRange = true
        view.frame = CGRect(origin: .zero, size: view.intrinsicContentSize)
        view.appearance = NSAppearance(named: appearance)
        view.contrastOverride = high
        return view
    }

    @Test(arguments: appearances)
    func theBandOfARangeIsStrongerAndReachesThreeToOne(appearance: NSAppearance.Name) throws {
        func band(high: Bool) throws -> CGFloat {
            let view = Self.month(appearance, high: high)
            let index = try #require(
                view.grid.days.firstIndex { Calendar(identifier: .gregorian).component(.day, from: $0.date) == 10 })
            let mark = view.markRect(at: index)
            // The band between two day numbers, and the surface above the grid.
            let inside = try Self.pixel(view, at: CGPoint(x: mark.minX + 1, y: mark.midY))
            let surface = try Self.pixel(view, at: CGPoint(x: mark.midX, y: mark.minY - 2))
            return Self.contrast(inside, surface)
        }
        let normal = try band(high: false)
        let high = try band(high: true)

        #expect(high > normal)
        #expect(high >= 3, "\(high)")
    }

    @Test(arguments: appearances)
    func aPressedPartOfTheStepperIsStronger(appearance: NSAppearance.Name) throws {
        func pressed(high: Bool) throws -> CGFloat {
            let stepper = StepperView()
            stepper.scheduler = ManualScheduler().scheduler
            stepper.frame = CGRect(origin: .zero, size: stepper.intrinsicContentSize)
            stepper.appearance = NSAppearance(named: appearance)
            stepper.contrastOverride = high
            let point = CGPoint(x: stepper.bounds.midX - 3, y: stepper.bounds.height / 4)
            let plain = try Self.pixel(stepper, at: point)
            stepper.press(.up)
            let marked = try Self.pixel(stepper, at: point)
            return Self.contrast(marked, plain)
        }
        #expect(try pressed(high: true) > pressed(high: false))
    }

    @Test(arguments: appearances)
    func theDisabledLookKeepsMoreOfTheControl(appearance: NSAppearance.Name) {
        func opacity(high: Bool) -> CGFloat {
            let view = Self.month(appearance, high: high)
            view.isEnabled = false
            return view.alphaValue
        }
        #expect(opacity(high: true) > opacity(high: false))
        #expect(opacity(high: false) < 1)
    }
}
