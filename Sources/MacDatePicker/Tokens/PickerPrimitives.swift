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
    /// `docs/research/2026-12-native-picker-internals.md`.
    enum NativeField {
        /// From the edge of the field to its text, on each of the four sides.
        static let textInset: CGFloat = 2.5
        /// How far the field passes a stepper higher than its own line, above and below, in a
        /// window (#144).
        static let fieldPastStepper: CGFloat = 1
        /// How far the mark of the selected segment passes the segment, left and right, in a key
        /// window (#145).
        static let segmentMarkOutset: CGFloat = 1

        /// The stepper at one control size.
        struct Stepper: Equatable {
            /// The room the stepper takes beside the field, the gap included.
            let cellWidth: CGFloat
            /// The height the stepper is drawn with.
            let height: CGFloat
            /// The height of the control in the stepper style.
            let controlHeight: CGFloat
            /// The point size of the arrows: about 8 x 5 pt at the regular size, as the native
            /// stepper draws them in the captures of #14 (#40).
            let glyphSize: CGFloat
        }

        private static let regularStepper = Stepper(cellWidth: 20, height: 20, controlHeight: 24, glyphSize: 9)

        /// The stepper of a control size, read by its name, so every size has its own values.
        static func stepper(for size: NSControl.ControlSize) -> Stepper {
            switch size {
            case .mini: Stepper(cellWidth: 13, height: 16, controlHeight: 16, glyphSize: 6)
            case .small: Stepper(cellWidth: 17, height: 18, controlHeight: 20, glyphSize: 8)
            case .regular: regularStepper
            case .large: Stepper(cellWidth: 23, height: 28, controlHeight: 28, glyphSize: 12)
            case .extraLarge: Stepper(cellWidth: 30, height: 36, controlHeight: 36, glyphSize: 14)
            @unknown default: regularStepper
            }
        }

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
        /// Today's circle, measured on `UICalendarView` of iPadOS 27.2 (#60).
        static let todayCircle: CGFloat = 0.12
        static let dimmed: CGFloat = 0.45
        static let pressed: CGFloat = 0.12
        /// The stronger values under Increase Contrast, as Apple's system colours have a stronger
        /// variant (#96): a darker press, and a disabled look that keeps more of the control.
        static let dimmedHighContrast: CGFloat = 0.6
        static let pressedHighContrast: CGFloat = 0.3
        /// Two steps of an 8-bit colour component.
        static let sameColor: CGFloat = 0.008
    }
}
