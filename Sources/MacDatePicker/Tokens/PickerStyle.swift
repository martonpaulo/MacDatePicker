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
        /// The colour of the selection: the tint the app gave, or the system accent colour.
        static func accent(_ tint: NSColor?) -> NSColor { tint ?? .controlAccentColor }
        /// The mark of the field's selected segment: the tint the app gave, or the colour the
        /// native field marks it with in a key window, the system's selected content (#37).
        static func segmentMark(_ tint: NSColor?) -> NSColor { tint ?? .selectedContentBackgroundColor }
        /// Text on the accent colour.
        static var onAccent: NSColor { .alternateSelectedControlTextColor }
        static var surface: NSColor { .controlBackgroundColor }
        /// The ground of a window whose view draws its own surface, such as the calendar overlay.
        static var clearGround: NSColor { .clear }
        /// The text of the text styles, the native default of `textColor`.
        static var controlText: NSColor { .controlTextColor }
        /// The dashes of a field that holds no date.
        static var placeholderText: NSColor { .placeholderTextColor }
        /// The half of the stepper under a press, stronger under Increase Contrast (#96).
        static func pressed(highContrast: Bool) -> NSColor {
            text.withAlphaComponent(
                highContrast ? PickerPrimitive.Opacity.pressedHighContrast : PickerPrimitive.Opacity.pressed)
        }
        static var outline: NSColor { .separatorColor }
        /// The box of the text styles, as the native text field draws it on a window and in a
        /// grouped form: the system's text background, on macOS 27 a little darker in dark (#188). The
        /// native field of macOS 26 has no such shade, measured there in a shown window (#191).
        static func fieldSurface(dark: Bool) -> NSColor {
            let background = NSColor.textBackgroundColor
            guard dark, #available(macOS 27, *) else { return background }
            return background.blended(withFraction: PickerPrimitive.NativeField.darkShade, of: .black) ?? background
        }
        /// The outline of that box. No one colour of the system gives it in both appearances;
        /// under Increase Contrast it is the system's separator, which grows stronger there.
        static func fieldOutline(dark: Bool, highContrast: Bool) -> NSColor {
            if highContrast { return outline }
            return dark ? .tertiarySystemFill : .secondarySystemFill
        }
        /// The arrows of the stepper, quiet in a window that is not key, as the native ones.
        static func stepperGlyph(inKeyWindow: Bool) -> NSColor { inKeyWindow ? text : secondaryText }
        /// The ground of the stepper: the native stepper's grey, black at 8 % in light and white
        /// at 8 % in dark, measured in the captures of #14.
        static var stepperGround: NSColor { .secondarySystemFill }
        /// The system orange, as the hand of Apple's Clock; red keeps its meaning of an error (#94).
        static var secondsHand: NSColor { .systemOrange }
        /// The band of a range. Under Increase Contrast it keeps this fill and gains an outline in
        /// the accent colour: a stronger fill would hide the ends and today's number (#96).
        static func rangeBand(_ tint: NSColor?) -> NSColor {
            accent(tint).withAlphaComponent(PickerPrimitive.Opacity.band)
        }
        /// The circle behind today's number: the tint at the strength `UICalendarView` of
        /// iPadOS 27.2 draws it with (#105).
        static func todayCircle(_ tint: NSColor?) -> NSColor {
            accent(tint).withAlphaComponent(PickerPrimitive.Opacity.todayCircle)
        }
        /// A mark under a day number that has no colour of its own.
        static var mark: NSColor { secondaryText }
        /// A day that cannot be selected. It reads no stronger than a day of another month: the
        /// system's own quiet label, which keeps its contrast in each appearance and under
        /// Increase Contrast. A fixed alpha here replaced the label's lower one and read stronger.
        static var unavailableText: NSColor { quietText }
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
        /// The text styles' field: the system font at its own size, as the native default, with
        /// digits of one width.
        static var field: NSFont { field(for: .regular) }
        /// The field's font at a control size, as SwiftUI gives the native field (#95).
        static func field(for size: NSControl.ControlSize) -> NSFont {
            .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize(for: size), weight: .regular)
        }
        /// The arrows of the stepper, which grow with the control size up to the regular one; the
        /// two smallest are heavier, as natively.
        static func stepperGlyph(for size: NSControl.ControlSize) -> NSImage.SymbolConfiguration {
            let isSmall = size == .mini || size == .small
            return NSImage.SymbolConfiguration(
                pointSize: PickerPrimitive.NativeField.size(for: size).glyphSize, weight: isSmall ? .semibold : .medium)
        }
        /// The dot of the month's title row and the symbol of the month and year menu.
        static var glyph: NSImage.SymbolConfiguration {
            NSImage.SymbolConfiguration(pointSize: smallSize, weight: .semibold)
        }
        /// The month's arrows: the `title3` style in semibold, as the iPad's date controls draw
        /// their chevrons (#87).
        static var navigationGlyph: NSImage.SymbolConfiguration {
            NSImage.SymbolConfiguration(
                pointSize: NSFont.preferredFont(forTextStyle: .title3).pointSize, weight: .semibold)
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
        /// From the edge of the text styles' field, without its outline, to its text.
        static let fieldInset = PickerPrimitive.NativeField.textInset
        /// The same for a field with no bezel.
        static let plainFieldInset = PickerPrimitive.NativeField.plainTextInset
        /// Between the field and its stepper.
        static let stepperGap = PickerPrimitive.NativeField.stepperGap
        /// How far the mark of the selected segment passes the segment's text, left and right.
        static let segmentMarkOutset = PickerPrimitive.NativeField.segmentMarkOutset
        /// Between the field and the calendar overlay under it.
        static let overlayGap = PickerPrimitive.Points.pt4
    }

    /// The stepper of the text styles, as the native stepper at each control size.
    enum Stepper {
        static func size(for size: NSControl.ControlSize) -> CGSize {
            PickerPrimitive.NativeField.size(for: size).stepper
        }
    }

    /// The tint SwiftUI gives, as the AppKit colour the control draws with.
    enum Tint {
        /// How far two colour components may lie apart and still be the same colour.
        static let sameColor = PickerPrimitive.Opacity.sameColor

        /// The tint a sampled point shows, or `nil` when it is the accent colour.
        /// - Parameter point: A point of an sRGB picture. AppKit reads it as a colour of another
        ///   space with the same numbers, so the numbers are taken as they are.
        static func tint(sampled point: NSColor, accent: CGColor) -> NSColor? {
            guard let accent = NSColor(cgColor: accent)?.usingColorSpace(.sRGB) else { return nil }
            let drawn = NSColor(
                srgbRed: point.redComponent, green: point.greenComponent, blue: point.blueComponent,
                alpha: point.alphaComponent)
            let apart = [
                drawn.redComponent - accent.redComponent, drawn.greenComponent - accent.greenComponent,
                drawn.blueComponent - accent.blueComponent, drawn.alphaComponent - accent.alphaComponent,
            ]
            return apart.contains { abs($0) > sameColor } ? drawn : nil
        }
    }

    enum Timing {
        /// How long a typed digit waits for a second one before it becomes final.
        static let pendingDigit = PickerPrimitive.NativeField.pendingDigitDelay
    }

    enum Radius {
        static let surface = PickerPrimitive.Points.pt14
        /// The stepper, and the text styles' field without its outline.
        static func field(for size: NSControl.ControlSize) -> CGFloat {
            PickerPrimitive.NativeField.size(for: size).cornerRadius
        }
        /// The mark behind the selected segment.
        static let segment = PickerPrimitive.Points.pt3
    }

    enum Stroke {
        static let outline = PickerPrimitive.Stroke.hairline
        /// The outline sits on whole pixels when it is inset by half its width.
        static let outlineInset = outline / 2
        /// The outline of a range's band under Increase Contrast (#96).
        static let rangeBandHighContrast = PickerPrimitive.Stroke.fine
    }

    enum Opacity {
        static let enabled: CGFloat = 1

        /// The opacity of a disabled view, stronger under Increase Contrast (#96).
        static func disabled(highContrast: Bool) -> CGFloat {
            highContrast ? PickerPrimitive.Opacity.dimmedHighContrast : PickerPrimitive.Opacity.dimmed
        }
    }

    enum Target {
        /// The pointer target the Human Interface Guidelines recommend on macOS, and the smallest
        /// of the graphical style: a navigation control of the month and the AM/PM word of the
        /// clock (#87, #158). The stepper of the text styles takes the native sizes of `Stepper`
        /// instead, as natively.
        static let recommended = PickerPrimitive.Points.pt28
        /// How near a press must be to a thin part, such as a clock hand, to take it.
        static let grabDistance = PickerPrimitive.Points.pt8
    }
}

extension NSAppearance {
    /// Whether the appearance is dark, whatever its contrast.
    var isDark: Bool { bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }

    /// Whether the appearance is one of Increase Contrast's, light or dark. AppKit gives a view
    /// such an appearance while the setting is on; one made by its name is the plain one, so the
    /// system's flag is read too.
    var isHighContrast: Bool {
        let names: [NSAppearance.Name] = [
            .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
        ]
        let match = bestMatch(from: names)
        return match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua
            || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }
}
