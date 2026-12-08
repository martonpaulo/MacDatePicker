import AppKit

/// What each value means in the control: the role of a colour, a font, a space or an opacity.
/// Colours are the system's semantic colours and fonts are the system's text styles, so the
/// appearance, the accent colour, the contrast setting and the text size follow the system.
enum PickerStyle {
    enum Color {
        static var text: NSColor { .labelColor }
        static var secondaryText: NSColor { .secondaryLabelColor }
        /// Days of another month, and the minute marks.
        static var quietText: NSColor { .tertiaryLabelColor }
        static var accent: NSColor { .controlAccentColor }
        /// Text on the accent colour.
        static var onAccent: NSColor { .alternateSelectedControlTextColor }
        static var surface: NSColor { .controlBackgroundColor }
        static var outline: NSColor { .separatorColor }
        static var secondsHand: NSColor { .systemRed }
        static var rangeBand: NSColor { accent.withAlphaComponent(PickerPrimitive.Opacity.band) }
        /// A day outside the allowed dates.
        static var unavailableText: NSColor { quietText.withAlphaComponent(PickerPrimitive.Opacity.faint) }
    }

    enum Font {
        private static var bodySize: CGFloat { NSFont.preferredFont(forTextStyle: .body).pointSize }
        private static var smallSize: CGFloat { NSFont.preferredFont(forTextStyle: .subheadline).pointSize }

        static var title: NSFont { .systemFont(ofSize: bodySize, weight: .semibold) }
        static var weekday: NSFont { .systemFont(ofSize: smallSize, weight: .medium) }
        static var day: NSFont { .monospacedDigitSystemFont(ofSize: bodySize, weight: .regular) }
        static var selectedDay: NSFont { .monospacedDigitSystemFont(ofSize: bodySize, weight: .semibold) }
        static var today: NSFont { .monospacedDigitSystemFont(ofSize: bodySize, weight: .bold) }
        static var numeral: NSFont { .monospacedDigitSystemFont(ofSize: bodySize, weight: .medium) }
        static var dayPeriod: NSFont { .systemFont(ofSize: smallSize, weight: .medium) }
        /// The arrows and the dot of the month's title row.
        static var glyph: NSImage.SymbolConfiguration {
            NSImage.SymbolConfiguration(pointSize: smallSize, weight: .semibold)
        }
    }

    enum Spacing {
        /// From the outline of a surface to its content.
        static let surfacePadding = PickerPrimitive.Points.pt12
        /// Between the rows of a surface.
        static let rowGap = PickerPrimitive.Points.pt4
        /// From the edge of a column to the text that starts it.
        static let textInset = PickerPrimitive.Points.pt8
        /// Above and below a hairline that divides a surface.
        static let dividerInset = PickerPrimitive.Points.pt14
        /// Around a part that shares a surface with another.
        static let partMargin = PickerPrimitive.Points.pt22
    }

    enum Radius {
        static let surface = PickerPrimitive.Points.pt14
    }

    enum Stroke {
        static let outline = PickerPrimitive.Stroke.hairline
        /// The outline sits on whole pixels when it is inset by half its width.
        static let outlineInset = outline / 2
    }

    enum Opacity {
        static let disabled = PickerPrimitive.Opacity.dimmed
        static let enabled: CGFloat = 1
    }

    enum Target {
        /// The smallest pointer target of the control.
        static let minimum = PickerPrimitive.Points.pt20
        /// How near a press must be to a thin part, such as a clock hand, to take it.
        static let grabDistance = PickerPrimitive.Points.pt8
    }
}

extension NSBezierPath {
    /// Fills the path as a control surface and outlines it with a hairline.
    func drawAsSurface() {
        PickerStyle.Color.surface.setFill()
        fill()
        PickerStyle.Color.outline.setStroke()
        lineWidth = PickerStyle.Stroke.outline
        stroke()
    }
}

extension NSView {
    /// The view's bounds, inset so that a hairline outline sits on whole pixels.
    var outlineRect: CGRect {
        bounds.insetBy(dx: PickerStyle.Stroke.outlineInset, dy: PickerStyle.Stroke.outlineInset)
    }

    /// Dims the whole view when it is disabled.
    func dim(_ dimmed: Bool) {
        alphaValue = dimmed ? PickerStyle.Opacity.disabled : PickerStyle.Opacity.enabled
    }
}
