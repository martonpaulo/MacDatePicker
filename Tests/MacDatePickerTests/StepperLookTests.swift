import AppKit
import Testing

@testable import MacDatePicker

/// The stepper at rest has the ground and the arrow colour of the native stepper of macOS 27, in
/// light and in dark, and its arrows meet the contrast of a control (#40). Both steppers are drawn
/// with no window on the window's background, and their pixels are read.
@Suite struct StepperLookTests {
    /// The smallest contrast of a part of a control the interface standard accepts (WCAG 2.2,
    /// 1.4.11).
    private static let controlContrast = 3.0

    /// A drawn pixel, as its red, green and blue components from 0 to 255.
    private struct Pixel: Hashable {
        let red: Int
        let green: Int
        let blue: Int

        /// The relative luminance of WCAG 2.2.
        var luminance: Double {
            func linear(_ value: Int) -> Double {
                let value = Double(value) / 255
                return value <= 0.040_45 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }

        func contrast(with other: Pixel) -> Double {
            let (light, dark) = (max(luminance, other.luminance), min(luminance, other.luminance))
            return (light + 0.05) / (dark + 0.05)
        }

        func distance(to other: Pixel) -> Int {
            max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
        }
    }

    /// What a stepper shows at rest: the window's background, the colour most of its pixels have
    /// apart from that background, and the pixel that stands out most from the ground.
    private struct Look {
        let background: Pixel
        let ground: Pixel
        let arrow: Pixel
    }

    private static func look(of view: NSView, dark: Bool) throws -> Look {
        let appearance = try #require(NSAppearance(named: dark ? .darkAqua : .aqua))
        view.appearance = appearance
        let scale = 2
        let size = view.bounds.size
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = size
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        appearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            CGRect(origin: .zero, size: size).fill()
            view.displayIgnoringOpacity(view.bounds, in: context)
        }
        NSGraphicsContext.restoreGraphicsState()

        var counts: [Pixel: Int] = [:]
        var pixels: [Pixel] = []
        for y in 0..<bitmap.pixelsHigh {
            for x in 0..<bitmap.pixelsWide {
                let color = try #require(bitmap.colorAt(x: x, y: y))
                let pixel = Pixel(
                    red: Int((color.redComponent * 255).rounded()), green: Int((color.greenComponent * 255).rounded()),
                    blue: Int((color.blueComponent * 255).rounded()))
                pixels.append(pixel)
                counts[pixel, default: 0] += 1
            }
        }
        let byCount = counts.sorted { $0.value > $1.value }.map(\.key)
        let background = try #require(pixels.first)
        let ground = try #require(byCount.first { $0.distance(to: background) > 3 })
        let arrow = try #require(pixels.max { $0.contrast(with: ground) < $1.contrast(with: ground) })
        return Look(background: background, ground: ground, arrow: arrow)
    }

    private static func native() -> NSStepper {
        let stepper = NSStepper(frame: .zero)
        stepper.controlSize = .regular
        stepper.sizeToFit()
        return stepper
    }

    @Test(arguments: [false, true])
    func theStepperHasTheGroundAndTheArrowsOfTheNativeOne(dark: Bool) throws {
        let harness = FieldHarness(.yearMonthDay)
        let ours = try Self.look(of: harness.control.stepper, dark: dark)
        let native = try Self.look(of: Self.native(), dark: dark)

        #expect(ours.background == native.background)
        #expect(ours.ground.distance(to: native.ground) <= 4, "ground \(ours.ground), native \(native.ground)")
        #expect(ours.arrow.distance(to: native.arrow) <= 12, "arrows \(ours.arrow), native \(native.arrow)")
        #expect(
            ours.arrow.contrast(with: ours.ground) >= Self.controlContrast,
            "arrows read \(ours.arrow.contrast(with: ours.ground)):1")

        try Snapshot.write(harness.control, named: "stepper\(dark ? "-dark" : "")", dark: dark)
    }
}
