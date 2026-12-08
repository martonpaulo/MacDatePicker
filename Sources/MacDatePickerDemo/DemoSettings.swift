import AppKit
import SwiftUI

/// What the Debug menu chooses for every picker of the window, with no relaunch.
struct DemoSettings: Equatable {
    /// The locales the Debug menu offers. The last one carries the Japanese calendar.
    static let localeIdentifiers = ["en_US", "pt_BR", "ar", "ja@calendar=japanese"]

    /// `nil` follows the system until the Debug menu chooses.
    var isDark: Bool?
    var localeIdentifier = DemoSettings.localeIdentifiers[0] {
        didSet { isRightToLeft = locale.language.characterDirection == .rightToLeft }
    }
    /// Follows the locale when the locale changes; the Debug menu sets it alone after that.
    var isRightToLeft = false

    var locale: Locale { Locale(identifier: localeIdentifier) }

    var calendar: Calendar {
        var calendar = locale.calendar
        calendar.locale = locale
        return calendar
    }

    var appearance: NSAppearance? {
        isDark.flatMap { NSAppearance(named: $0 ? .darkAqua : .aqua) }
    }

    var appKitDirection: NSUserInterfaceLayoutDirection { isRightToLeft ? .rightToLeft : .leftToRight }
    var swiftUIDirection: LayoutDirection { isRightToLeft ? .rightToLeft : .leftToRight }

    /// The name of a locale as the person's own language writes it, so the menu holds no word.
    static func title(of identifier: String) -> String {
        Locale.current.localizedString(forIdentifier: identifier) ?? identifier
    }
}

/// The synthetic values the pickers show: one instant, and what is derived from it.
enum DemoData {
    /// 17 December 2026, 15:30:20, in the calendar and the time zone of the person.
    private static let sample = DateComponents(year: 2026, month: 12, day: 17, hour: 15, minute: 30, second: 20)
    static let minuteInterval = 15

    static var date: Date { Calendar(identifier: .gregorian).date(from: sample) ?? .now }

    /// The month of the sample date, as the earliest and the latest allowed date.
    static func month(in calendar: Calendar) -> ClosedRange<Date> {
        guard let month = calendar.dateInterval(of: .month, for: date) else { return date...date }
        return month.start...max(month.start, month.end.addingTimeInterval(-1))
    }

    /// The length of a range of one week from the sample date.
    static func week(in calendar: Calendar) -> TimeInterval {
        calendar.date(byAdding: .weekOfYear, value: 1, to: date)?.timeIntervalSince(date) ?? 0
    }

    /// The sample day, the day after it and the same day of the next week. The leap month flag
    /// is cleared, because the control does not mark a day that carries it as `false`
    /// (https://github.com/martonpaulo/MacDatePicker/issues/19).
    static func days(in calendar: Calendar) -> Set<DateComponents> {
        let later = [(Calendar.Component.day, 0), (.day, 1), (.weekOfYear, 1)].compactMap {
            calendar.date(byAdding: $0.0, value: $0.1, to: date)
        }
        return Set(
            later.map {
                var day = calendar.dateComponents([.era, .year, .month, .day], from: $0)
                day.isLeapMonth = nil
                return day
            })
    }

    /// The week of the sample date, as a picker of a week holds it.
    static func weekOfYear(in calendar: Calendar) -> DateComponents {
        calendar.dateComponents([.era, .weekOfYear, .yearForWeekOfYear], from: date)
    }

    /// The sample day as text a field takes from the pasteboard.
    static var pasteText: String { date.formatted(.iso8601.year().month().day()) }

    static func isWeekend(_ day: Date, in calendar: Calendar) -> Bool { calendar.isDateInWeekend(day) }
}
