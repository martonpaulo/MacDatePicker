import AppKit
import Testing

@testable import MacDatePicker

/// The month's arrows and dot are drawn at the value of their colour, the tint or the accent colour
/// as in the iPad's date controls, and stand out from the surface (#49, #87).
@Suite struct MonthSymbolContrastTests {
    private static func view(dark: Bool) -> MonthView {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let day = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12)) ?? .distantPast
        let view = MonthView(
            model: MonthView.Model(
                displayedMonth: day, selection: day...day, today: day, allowed: nil, calendar: calendar,
                locale: Locale(identifier: "en_US")))
        view.frame = CGRect(origin: .zero, size: view.intrinsicContentSize)
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        return view
    }

    /// The relative luminance of WCAG 2, from the colour's sRGB components.
    private static func luminance(_ color: NSColor) -> CGFloat {
        let rgb = color.usingColorSpace(.sRGB) ?? color
        func linear(_ value: CGFloat) -> CGFloat {
            value <= 0.039_28 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent)
            + 0.0722 * linear(rgb.blueComponent)
    }

    private static func contrast(_ first: CGFloat, _ second: CGFloat) -> CGFloat {
        (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    /// Pixels for each point: a thin arrow has pixels fully inside its stroke only above one.
    private static let scale = 4

    /// The view drawn at `scale` pixels for each point.
    private static func picture(of view: NSView) throws -> NSBitmapImageRep {
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * scale,
                pixelsHigh: Int(view.bounds.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// The luminance of the pixel of a rectangle, in points, that differs most from the surface.
    private static func strongest(in rect: CGRect, of picture: NSBitmapImageRep, surface: CGFloat) -> CGFloat {
        var best = surface
        for y in Int(rect.minY) * scale..<Int(rect.maxY) * scale {
            for x in Int(rect.minX) * scale..<Int(rect.maxX) * scale {
                guard let pixel = picture.colorAt(x: x, y: y) else { continue }
                let value = luminance(pixel)
                if abs(value - surface) > abs(best - surface) { best = value }
            }
        }
        return best
    }

    @Test(arguments: [false, true])
    func theArrowsAndTheDotHaveTheValueOfTheirTokenAndAtLeastThreeToOne(dark: Bool) throws {
        let view = Self.view(dark: dark)
        // Another month than the selected date's, so the dot has a month to go to (#189).
        view.navigate(.next)
        let picture = try Self.picture(of: view)
        let previous = view.navigationRect(.previous)
        let surfacePixel = try #require(
            picture.colorAt(x: (Int(previous.minX) + 1) * Self.scale, y: (Int(previous.minY) + 1) * Self.scale))
        let surface = Self.luminance(surfacePixel)
        // The colour over the surface.
        var token = NSColor.clear
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            token = PickerStyle.Color.accent(nil).usingColorSpace(.sRGB) ?? .clear
        }
        let ground = surfacePixel.usingColorSpace(.sRGB) ?? surfacePixel
        let alpha = token.alphaComponent
        let expected = Self.luminance(
            NSColor(
                srgbRed: token.redComponent * alpha + ground.redComponent * (1 - alpha),
                green: token.greenComponent * alpha + ground.greenComponent * (1 - alpha),
                blue: token.blueComponent * alpha + ground.blueComponent * (1 - alpha), alpha: 1))

        for control in MonthNavigationControl.allCases {
            let symbol = Self.strongest(in: view.navigationRect(control), of: picture, surface: surface)
            #expect(Self.contrast(symbol, surface) >= 3, "\(control) dark: \(dark)")
            #expect(
                abs(Self.contrast(symbol, surface) - Self.contrast(expected, surface)) < 0.3,
                "\(control): \(Self.contrast(symbol, surface)) against the token's \(Self.contrast(expected, surface))")
        }
    }

    /// An arrow with no month to go to is not drawn in the tint, which invites a click (#87, #59).
    @Test func anArrowWithNoMonthToGoToTakesTheColourOfAnUnavailableDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        func day(_ number: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: number, hour: 12)) ?? .distantPast
        }
        func arrows(allowed: ClosedRange<Date>?) throws -> (previous: CGFloat, next: CGFloat, surface: CGFloat) {
            let view = MonthView(
                model: MonthView.Model(
                    displayedMonth: day(17), selection: day(17)...day(17), today: day(17), allowed: allowed,
                    calendar: calendar, locale: Locale(identifier: "en_US")))
            view.frame = CGRect(origin: .zero, size: view.intrinsicContentSize)
            view.appearance = NSAppearance(named: .aqua)
            let picture = try Self.picture(of: view)
            let previous = view.navigationRect(.previous)
            let surface = Self.luminance(
                try #require(
                    picture.colorAt(x: (Int(previous.minX) + 1) * Self.scale, y: (Int(previous.minY) + 1) * Self.scale))
            )
            return (
                Self.strongest(in: previous, of: picture, surface: surface),
                Self.strongest(in: view.navigationRect(.next), of: picture, surface: surface), surface
            )
        }
        let open = try arrows(allowed: nil)
        // December 2026 only: neither arrow has a month to go to.
        let closed = try arrows(allowed: day(1)...day(31))

        #expect(Self.contrast(closed.previous, closed.surface) < Self.contrast(open.previous, open.surface) - 1)
        #expect(Self.contrast(closed.next, closed.surface) < Self.contrast(open.next, open.surface) - 1)
    }

    /// Each target of the title row has the size the Human Interface Guidelines recommend on macOS,
    /// and none overlaps another or the title with its menu symbol, in long titles too (#87).
    @Test(arguments: ["en_US", "pt_BR", "de_DE", "ru_RU", "fi_FI", "ar", "ja_JP", "fr_FR"])
    func theTargetsOfTheTitleRowHaveTheRecommendedSizeAndRoom(locale: String) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        for month in 1...12 {
            let day = calendar.date(from: DateComponents(year: 2026, month: month, day: 15)) ?? .distantPast
            let view = MonthView(
                model: MonthView.Model(
                    displayedMonth: day, selection: day...day, today: day, allowed: nil, calendar: calendar,
                    locale: Locale(identifier: locale)))
            view.model.jumps = true
            view.frame = CGRect(origin: .zero, size: view.intrinsicContentSize)
            let rects = MonthNavigationControl.allCases.map(view.navigationRect)

            for rect in rects {
                #expect(rect.width >= 28 && rect.height >= 28)
                #expect(view.bounds.contains(rect))
                #expect(!rect.intersects(view.jumpRect), "\(locale) \(month)")
            }
            #expect(!rects[0].intersects(rects[1].insetBy(dx: 0.5, dy: 0.5)))
            #expect(!rects[1].intersects(rects[2].insetBy(dx: 0.5, dy: 0.5)))
        }
    }

    @Test func aSymbolIsKeptByItsNameItsConfigurationAndItsColour() {
        let small = NSImage.SymbolConfiguration(pointSize: 10, weight: .regular)
        let same = NSImage.SymbolConfiguration(pointSize: 10, weight: .regular)
        let large = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)

        // Two configurations made alike are one key, so a view that makes its configuration on
        // each draw keeps one image.
        #expect(small == same && small.hashValue == same.hashValue)
        #expect(small != large)
    }

    /// A view that draws one symbol in two colours.
    private final class TwoColours: PickerPartView {
        override func draw(_ dirtyRect: NSRect) {
            draw(symbol: "circlebadge.fill", color: .systemRed, centeredAt: CGPoint(x: 10, y: 10))
            draw(symbol: "circlebadge.fill", color: .systemBlue, centeredAt: CGPoint(x: 30, y: 10))
        }
    }

    @Test func oneSymbolInTwoColoursIsDrawnInEach() throws {
        let view = TwoColours(frame: CGRect(x: 0, y: 0, width: 40, height: 20))
        let picture = try Offscreen.picture(of: view)
        let red = try #require(picture.colorAt(x: 10, y: 10)?.usingColorSpace(.deviceRGB))
        let blue = try #require(picture.colorAt(x: 30, y: 10)?.usingColorSpace(.deviceRGB))

        #expect(red.redComponent > red.blueComponent)
        #expect(blue.blueComponent > blue.redComponent)
    }
}
