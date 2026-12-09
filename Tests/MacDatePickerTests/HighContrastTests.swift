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

    /// A translucent pixel as it shows over an opaque colour.
    private static func over(_ pixel: NSColor, _ ground: NSColor) -> NSColor {
        let top = pixel.usingColorSpace(.sRGB) ?? pixel
        let bottom = ground.usingColorSpace(.sRGB) ?? ground
        let alpha = top.alphaComponent
        func mix(_ one: CGFloat, _ other: CGFloat) -> CGFloat { one * alpha + other * (1 - alpha) }
        return NSColor(
            srgbRed: mix(top.redComponent, bottom.redComponent), green: mix(top.greenComponent, bottom.greenComponent),
            blue: mix(top.blueComponent, bottom.blueComponent), alpha: 1)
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

    /// The view drawn at four pixels for each point, so a thin outline has whole pixels.
    private static func picture(_ view: NSView) throws -> NSBitmapImageRep {
        let scale = 4
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * scale,
                pixelsHigh: Int(view.bounds.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// Under Increase Contrast the band has an edge of at least 3:1 against the surface, and its
    /// fill stays as it is, so the ends and today's number keep their contrast against it.
    @Test(arguments: appearances)
    func theBandOfARangeGainsAnEdgeOfThreeToOneAndKeepsItsFill(appearance: NSAppearance.Name) throws {
        func band(high: Bool) throws -> (edge: CGFloat, fill: NSColor) {
            let view = Self.month(appearance, high: high)
            let index = try #require(
                view.grid.days.firstIndex { Calendar(identifier: .gregorian).component(.day, from: $0.date) == 10 })
            let mark = view.markRect(at: index)
            let picture = try Self.picture(view)
            let x = Int(mark.minX + 1) * 4
            let surface = try #require(picture.colorAt(x: x, y: Int(mark.minY - 3) * 4))
            // The strongest pixel across the band's top edge, and the fill in its middle.
            let edge =
                try (Int(mark.minY - 1) * 4..<Int(mark.minY + 3) * 4).map { y in
                    Self.contrast(try #require(picture.colorAt(x: x, y: y)), surface)
                }.max() ?? 0
            let fill = try #require(picture.colorAt(x: x, y: Int(mark.midY) * 4))
            return (edge, fill)
        }
        let normal = try band(high: false)
        let high = try band(high: true)

        #expect(high.edge > normal.edge)
        #expect(high.edge >= 3, "\(high.edge)")
        #expect(Self.contrast(high.fill, normal.fill) < 1.05, "the fill is unchanged")
    }

    @Test(arguments: appearances)
    func aPressedPartOfTheStepperIsStronger(appearance: NSAppearance.Name) throws {
        func pressed(high: Bool) throws -> CGFloat {
            let stepper = StepperView()
            stepper.scheduler = ManualScheduler().scheduler
            stepper.frame = CGRect(origin: .zero, size: stepper.intrinsicContentSize)
            stepper.appearance = NSAppearance(named: appearance)
            stepper.contrastOverride = high
            // Inside the upper half, above its arrow: the arrow covers the half's middle, and the
            // rounded ends leave its corners outside the stepper.
            let point = CGPoint(x: stepper.bounds.midX, y: 2)
            // The stepper's ground is translucent, so each pixel is seen over the window's background.
            let ground = try #require(stepper.appearance).resolved(.windowBackgroundColor)
            let plain = try Self.over(Self.pixel(stepper, at: point), ground)
            stepper.press(.up)
            let marked = try Self.over(Self.pixel(stepper, at: point), ground)
            return Self.contrast(marked, plain)
        }
        let high = try pressed(high: true)
        let normal = try pressed(high: false)
        #expect(high > normal, "pressed \(high) against \(normal)")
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

extension NSAppearance {
    /// A dynamic colour as it is in this appearance.
    fileprivate func resolved(_ color: NSColor) -> NSColor {
        var resolved = color
        performAsCurrentDrawingAppearance { resolved = color.usingColorSpace(.sRGB) ?? color }
        return resolved
    }
}
