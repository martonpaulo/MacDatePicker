import Foundation

/// The times the analogue clock gives: a hand turned or stepped, and the other half of the day.
/// Each keeps the era, the day and the parts of the time the person did not change, and returns a
/// date the caller still checks against the allowed dates.
extension ClockFace {
    /// The hand a person turns or steps.
    package enum Hand: Sendable {
        case hour
        case minute
    }

    /// The date with a hand pointing at `turn`, a fraction of a full turn clockwise from twelve.
    /// The hour hand keeps the half of the day; the minute hand stops on the nearest minute the
    /// interval allows.
    package static func date(
        _ date: Date, turning hand: Hand, to turn: Double, interval: MinuteInterval = .standard, calendar: Calendar
    ) -> Date? {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        var hour = time.hour ?? 0
        var minute = time.minute ?? 0
        switch hand {
        case .minute:
            minute = interval.nearest(toMinute: turn * Double(MinuteInterval.minutesPerHour))
        case .hour:
            let onFace = Int((turn * Double(hourCount)).rounded()) % hourCount
            hour = onFace + (hour >= hourCount ? hourCount : 0)
        }
        return self.date(date, settingHour: hour, minute: minute, calendar: calendar)
    }

    /// The date moved by `amount` steps of a hand. Minutes carry into the hour; with a minute
    /// interval each step goes to the next minute the interval allows.
    package static func date(
        _ date: Date, stepping hand: Hand, by amount: Int, interval: MinuteInterval = .standard, calendar: Calendar
    ) -> Date? {
        var value = amount
        if hand == .minute, interval != .standard, amount != 0 {
            let minute = calendar.component(.minute, from: date)
            let target = interval.stepping(minute, amount > 0 ? .up : .down)
            let wraps = amount > 0 ? target <= minute : target >= minute
            value = target - minute + (wraps ? amount.signum() * MinuteInterval.minutesPerHour : 0)
        }
        return calendar.date(byAdding: hand == .hour ? .hour : .minute, value: value, to: date)
    }

    /// The date moved by `amount` seconds. Seconds carry into the minute, as minutes carry into
    /// the hour; the clock has no seconds hand to turn, so only a step moves them (#168).
    package static func date(_ date: Date, steppingSecondsBy amount: Int, calendar: Calendar) -> Date? {
        calendar.date(byAdding: .second, value: amount, to: date)
    }

    /// The same wall-clock time in the other half of the day. It is set, not added, so on the day
    /// of a daylight-saving change 00:30 becomes 12:30, not 13:30.
    package static func dateTogglingDayPeriod(_ date: Date, calendar: Calendar) -> Date? {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let hour = ((time.hour ?? 0) + hourCount) % (hourCount * 2)
        return self.date(date, settingHour: hour, minute: time.minute ?? 0, calendar: calendar)
    }

    /// The same wall-clock time in the half of the day whose AM or PM symbol starts with a letter,
    /// capital or not, as the iOS time control takes the letters (#92). The symbols are the
    /// calendar's, in its locale. A date already in that half comes back as it is; any other
    /// character, or a locale whose two symbols start alike, gives `nil`.
    package static func date(_ date: Date, typingDayPeriod character: Character, calendar: Calendar) -> Date? {
        let initials = [calendar.amSymbol, calendar.pmSymbol].map { $0.first?.lowercased() }
        guard initials[0] != initials[1], let half = initials.firstIndex(of: character.lowercased()) else {
            return nil
        }
        let isAfternoon = calendar.component(.hour, from: date) >= hourCount
        return (half == 1) == isAfternoon ? date : dateTogglingDayPeriod(date, calendar: calendar)
    }

    /// The date with its wall-clock hour and minute set. The era, the day, the second and the
    /// nanosecond stay, so a date of an earlier Japanese era keeps its era.
    package static func date(_ date: Date, settingHour hour: Int, minute: Int, calendar: Calendar) -> Date? {
        var parts = calendar.dateComponents([.era, .year, .month, .day, .second, .nanosecond], from: date)
        parts.hour = hour
        parts.minute = minute
        return calendar.date(from: parts)
    }
}
