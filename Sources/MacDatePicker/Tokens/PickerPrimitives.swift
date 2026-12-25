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

    /// Sizes measured on the native controls of macOS 27.2: the text field and the stepper for the
    /// text styles with their bezel (#188), and the date picker for the rest, recorded in
    /// `docs/research/2026-12-native-picker-internals.md`.
    enum NativeField {
        /// Between the widths of SwiftUI's number field with arrows on macOS 27: 80 with the arrows
        /// inside the box, as in a grouped form, and 103 with them beside it (#193).
        nonisolated static let widestWithArrowsInside: CGFloat = 92
        /// From the edge of the text field, without its outline, to its text.
        static let textInset = CGSize(width: 6, height: 4)
        /// From the edge of a date picker with no bezel to its text, on each of the four sides.
        static let plainTextInset = CGSize(width: 2.5, height: 2.5)
        /// Between the text field and the stepper beside it.
        static let stepperGap: CGFloat = 3
        /// How much darker than the system's text background the text field is in dark.
        static let darkShade: CGFloat = 0.2
        /// How far the mark of the selected segment passes the segment, left and right, in a key
        /// window (#145).
        static let segmentMarkOutset: CGFloat = 1

        /// What a control size sets: the stepper, and the corners it shares with the text field.
        struct Size: Equatable {
            let stepper: CGSize
            /// The corners of the stepper and of the text field, without its outline.
            let cornerRadius: CGFloat
            /// The point size of the arrows.
            let glyphSize: CGFloat
        }

        private static let regular = Size(stepper: CGSize(width: 20, height: 24), cornerRadius: 6, glyphSize: 13)

        /// The native stepper draws 20 points at the mini size, and 16 since macOS 27.3.
        private static let miniStepperHeight: CGFloat = if #available(macOS 27.3, *) { 16 } else { 20 }

        /// The values of a control size, read by its name, so every size has its own.
        static func size(for size: NSControl.ControlSize) -> Size {
            switch size {
            case .mini: Size(stepper: CGSize(width: 13, height: miniStepperHeight), cornerRadius: 4, glyphSize: 9)
            case .small: Size(stepper: CGSize(width: 17, height: 20), cornerRadius: 5, glyphSize: 10.5)
            case .regular: regular
            case .large: Size(stepper: CGSize(width: 23, height: 28), cornerRadius: 7, glyphSize: 13)
            case .extraLarge: Size(stepper: CGSize(width: 30, height: 36), cornerRadius: 9, glyphSize: 13)
            @unknown default: regular
            }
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
