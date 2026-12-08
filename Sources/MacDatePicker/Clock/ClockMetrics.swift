import AppKit

/// The sizes of the clock view, in points. The owner set them on the comparison sheet.
enum ClockMetrics {
    static let diameter: CGFloat = 180
    static let size = CGSize(width: diameter, height: diameter)
    static let radius = diameter / 2
    /// From the rim to the centre of an hour numeral.
    static let numeralInset: CGFloat = 24
    static let numeralTextSize: CGFloat = 13
    static let dayPeriodTextSize: CGFloat = 11
    /// From the centre down to the centre of the AM or PM symbol.
    static let dayPeriodOffset: CGFloat = 34
    static let dayPeriodHitSize = CGSize(width: 36, height: 20)
    static let tickOuterInset: CGFloat = 6
    static let tickInnerInset: CGFloat = 9.5
    static let ticks = 60
    static let ticksPerNumeral = 5

    /// A hand: how far it reaches past the centre on each side, and its width.
    struct Hand {
        let length: CGFloat
        let tail: CGFloat
        let width: CGFloat
    }

    static let hourHand = Hand(length: 40, tail: 8, width: 4.5)
    static let minuteHand = Hand(length: 62, tail: 9, width: 2.6)
    static let secondHand = Hand(length: 66, tail: 14, width: 1.2)
    static let hubRadius: CGFloat = 3.5
    /// Inside this distance from the centre a press takes the hour hand, outside it the minute hand.
    static let hourHandReach: CGFloat = 46
}
