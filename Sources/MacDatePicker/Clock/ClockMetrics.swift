import AppKit
import MacDatePickerKit

/// The sizes of the clock view. Each one composes a token; the owner set the values on the
/// comparison sheet.
enum ClockMetrics {
    static let diameter = PickerPrimitive.Points.pt180
    static let size = CGSize(width: diameter, height: diameter)
    static let radius = diameter / 2
    /// From the rim to the centre of an hour numeral.
    static let numeralInset = PickerPrimitive.Points.pt24
    /// From the centre down to the centre of the AM or PM symbol.
    static let dayPeriodOffset = PickerPrimitive.Points.pt36
    /// What a press on the AM or PM symbol takes, around its centre: the recommended target (#158).
    static let dayPeriodHitSize = CGSize(width: PickerPrimitive.Points.pt36, height: PickerStyle.Target.recommended)
    static let tickOuterInset = PickerPrimitive.Points.pt6
    static let tickInnerInset = PickerPrimitive.Points.pt10
    static let tickWidth = PickerPrimitive.Stroke.hairline
    /// One mark for each minute of an hour, and an hour numeral every five, from the rules.
    static let ticks = MinuteInterval.minutesPerHour
    static let ticksPerNumeral = MinuteInterval.minutesPerHour / ClockFace.hourCount
    /// One turn of a hand, and half of one, in degrees.
    static let fullTurn = ClockFace.degreesPerTurn
    static let halfTurn = ClockFace.degreesPerTurn / 2

    /// A hand: how far it reaches past the centre on each side, and its width.
    struct Hand {
        let length: CGFloat
        let tail: CGFloat
        let width: CGFloat
    }

    static let hourHand = Hand(
        length: PickerPrimitive.Points.pt40, tail: PickerPrimitive.Points.pt8, width: PickerPrimitive.Stroke.heavy)
    static let minuteHand = Hand(
        length: PickerPrimitive.Points.pt62, tail: PickerPrimitive.Points.pt8, width: PickerPrimitive.Stroke.medium)
    static let secondHand = Hand(
        length: PickerPrimitive.Points.pt66, tail: PickerPrimitive.Points.pt14, width: PickerPrimitive.Stroke.fine)
    static let hubRadius = PickerPrimitive.Points.pt4
    static let handGrabDistance = PickerStyle.Target.grabDistance
}
