import AppKit
import MacDatePickerKit

/// A mark the month draws under a day number, as `UICalendarView.Decoration`: a dot or an image.
///
/// The sizes are those of the control, in the proportions of the iOS decorations. On a selected
/// day a dot and a template image take the colour of the day number, so they stay readable.
nonisolated public struct MacDatePickerMark {
    /// The size of a mark, as `UICalendarView.DecorationSize`. Each raw value is written, as
    /// Apple writes those of its enumerations, so it never changes when a case is added.
    nonisolated public enum Size: Int, Sendable {
        /// A small mark, as `UICalendarView.DecorationSize.small`.
        case small = 0
        /// A mark of the middle size, as `UICalendarView.DecorationSize.medium`. The default.
        case medium = 1
        /// A large mark, as `UICalendarView.DecorationSize.large`.
        case large = 2
    }

    /// What assistive technology reads after the day's date. `nil`, the default, adds nothing:
    /// a mark has no word of its own.
    public var accessibilityLabel: String?

    let kind: MonthGrid.Day.Mark
    let image: NSImage?
    let color: NSColor?
    let size: Size

    /// A filled circle, as `UICalendarView.Decoration.default(color:size:)`.
    /// - Parameters:
    ///   - color: The colour of the dot. `nil` gives the control's own quiet colour.
    ///   - size: How large the dot is in the room under the day number.
    public static func dot(color: NSColor? = nil, size: Size = .medium) -> Self {
        Self(kind: .dot, image: nil, color: color, size: size)
    }

    /// An image, fitted by its longer side, as `UICalendarView.Decoration.image(_:color:size:)`.
    /// - Parameters:
    ///   - image: The image to draw under the day number.
    ///   - color: The tint of a template image, such as a system symbol. `nil` gives the
    ///     control's own quiet colour. An image that is not a template keeps its colours.
    ///   - size: How large the image is in the room under the day number.
    public static func image(_ image: NSImage, color: NSColor? = nil, size: Size = .medium) -> Self {
        Self(kind: .image, image: image, color: color, size: size)
    }
}
