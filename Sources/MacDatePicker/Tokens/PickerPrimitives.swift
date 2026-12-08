import AppKit

/// The raw scales of the control, in points. This file is the only place in the target that holds
/// a number: a semantic token gives a step its meaning, and a component composes semantic tokens.
/// `TokenLayerTests` fails when a number, a colour or a font appears outside the token layer.
enum PickerPrimitive {
    /// Lengths on a 2-point grid, named by their value.
    enum Points {
        static let pt3: CGFloat = 3
        static let pt4: CGFloat = 4
        static let pt5: CGFloat = 5
        static let pt6: CGFloat = 6
        static let pt8: CGFloat = 8
        static let pt10: CGFloat = 10
        static let pt12: CGFloat = 12
        static let pt14: CGFloat = 14
        static let pt20: CGFloat = 20
        static let pt22: CGFloat = 22
        static let pt24: CGFloat = 24
        static let pt26: CGFloat = 26
        static let pt28: CGFloat = 28
        static let pt30: CGFloat = 30
        static let pt36: CGFloat = 36
        static let pt40: CGFloat = 40
        static let pt62: CGFloat = 62
        static let pt66: CGFloat = 66
        static let pt180: CGFloat = 180
    }

    /// Sizes measured on the native control's text styles, recorded in
    /// `docs/research/2026-12-native-picker-internals.md`. A list holds one value per control
    /// size: mini, small, regular, large, extra large.
    enum NativeField {
        /// From the edge of the field to its text, on each of the four sides.
        static let textInset: CGFloat = 2.5
        static let stepperCellWidths: [CGFloat] = [13, 17, 20, 23, 30]
        /// The height the stepper is drawn with.
        static let stepperHeights: [CGFloat] = [16, 18, 20, 28, 36]
        /// The height of the control in the stepper style.
        static let stepperStyleHeights: [CGFloat] = [16, 20, 24, 28, 36]
        static let stepperGlyphSizes: [CGFloat] = [5, 6, 7, 9, 11]
        /// The alignment insets of the stepper style, at the top and at the side of the stepper:
        /// mini 0 and 2, small 2 and 2, from regular up 4 and 3. Constants, not a list, to keep
        /// the package under its size limit.
        static func stepperAlignment(_ size: NSControl.ControlSize) -> (top: CGFloat, side: CGFloat) {
            size == .mini ? (0, 2) : size == .small ? (2, 2) : (4, 3)
        }
        /// The seconds a typed digit waits for a second one.
        static let pendingDigitDelay: TimeInterval = 1
    }

    /// Line widths.
    enum Stroke {
        static let hairline: CGFloat = 1
        static let fine: CGFloat = 1.25
        static let medium: CGFloat = 2.5
        static let heavy: CGFloat = 4.5
    }

    enum Opacity {
        static let band: CGFloat = 0.27
        static let dimmed: CGFloat = 0.45
        static let pressed: CGFloat = 0.12
        /// The stronger values under Increase Contrast, as Apple's system colours have a stronger
        /// variant (#96): a darker press, and a disabled look that keeps more of the control.
        static let dimmedHighContrast: CGFloat = 0.6
        static let pressedHighContrast: CGFloat = 0.3
        /// Two steps of an 8-bit colour component.
        static let sameColor: CGFloat = 0.008
    }

    /// Angles in degrees, and the marks of a clock face.
    enum Turn {
        static let full = 360.0
        static let half = full / 2
        static let minutes = 60
        static let minutesPerNumeral = 5
    }
}
