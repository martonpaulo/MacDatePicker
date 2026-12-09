import Foundation

/// One month as the picker draws it: a title, seven weekday symbols and six weeks of days.
///
/// The grid always holds 42 days, as the native control does, so its height never changes between
/// months. Every word and digit comes from Foundation for the given calendar and locale.
package struct MonthGrid: Equatable, Sendable {
    /// One day cell of the grid.
    package struct Day: Equatable, Sendable {
        /// Where a selected day sits in the selection.
        package enum RangePosition: Equatable, Sendable {
            case single
            case start
            case middle
            case end
        }

        /// A mark the view draws on a day, as the decorations of `UICalendarView` that the product
        /// builds: a kind with no colour, size or image of its own, which the view takes from the
        /// app and the tokens. A custom view, as `UICalendarView.Decoration.customView`, is not
        /// built.
        package enum Mark: Equatable, Hashable, Sendable {
            /// A small dot below the day number, as `UICalendarView.Decoration.default`.
            case dot
            /// An image the app gives, as `UICalendarView.Decoration.image`.
            case image
        }

        /// The first instant of the day in the grid's calendar.
        package let date: Date
        /// The day number, in the digits of the locale.
        package let label: String
        /// Whether the day belongs to the displayed month, not to the month before or after it.
        package let isInDisplayedMonth: Bool
        package let isToday: Bool
        /// Whether the day lies inside the allowed dates and no rule refuses it.
        package fileprivate(set) var isSelectable: Bool
        /// The day's place in the selection, or `nil` when it is not selected.
        package fileprivate(set) var rangePosition: RangePosition?
        /// The day's mark, an extension, or `nil` for none, the native default.
        package var mark: Mark? = nil
    }

    package static let dayCount = 42
    package static let daysPerWeek = 7

    package let title: String
    /// Seven symbols, starting at the calendar's first weekday.
    package let weekdaySymbols: [String]
    package private(set) var days: [Day]

    /// - Parameters:
    ///   - month: Any instant inside the month to display.
    ///   - selection: The selected instants. A single date is a range whose bounds are equal.
    ///   - allowed: The allowed instants. `nil` allows every date.
    package init(
        displaying month: Date,
        selection: ClosedRange<Date>?,
        today: Date,
        allowed: ClosedRange<Date>? = nil,
        calendar: Calendar,
        locale: Locale
    ) {
        var calendar = calendar
        calendar.locale = locale
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)

        let monthStart = calendar.dateInterval(of: .month, for: month)?.start ?? month
        let leading =
            (calendar.component(.weekday, from: monthStart) - calendar.firstWeekday + Self.daysPerWeek)
            % Self.daysPerWeek
        let gridStart = calendar.date(byAdding: .day, value: -leading, to: monthStart) ?? monthStart

        let todayStart = calendar.startOfDay(for: today)
        let selected = selection.map {
            calendar.startOfDay(for: $0.lowerBound)...calendar.startOfDay(for: $0.upperBound)
        }
        let allowedDays = DayAvailability.allowedDays(allowed, calendar: calendar)

        formatter.dateFormat = "d"
        days = (0..<Self.dayCount).map { offset in
            // Each cell is the first instant of its own day: where a day starts at 01:00, as when
            // a zone's change is at midnight, a cell added to it would start the other days at
            // 01:00 too.
            let date = calendar.startOfDay(
                for: calendar.date(byAdding: .day, value: offset, to: gridStart) ?? gridStart)
            return Day(
                date: date,
                label: formatter.string(from: date),
                isInDisplayedMonth: calendar.isDate(date, equalTo: monthStart, toGranularity: .month),
                isToday: date == todayStart,
                isSelectable: allowedDays?.contains(date) ?? true,
                rangePosition: selected.flatMap { Self.position(of: date, in: $0) }
            )
        }

        formatter.setLocalizedDateFormatFromTemplate(Self.titleTemplate(calendar))
        title = formatter.string(from: monthStart)

        weekdaySymbols = days.prefix(Self.daysPerWeek).map { day in
            formatter.dateFormat = "cccccc"
            let short = formatter.string(from: day.date)
            guard short.count > Self.longestShortSymbol else { return short }
            formatter.dateFormat = "ccccc"
            return formatter.string(from: day.date)
        }
    }

    /// The same month with another selection. No word or digit is formatted again, so it is cheap
    /// enough to run on every step of a drag.
    package func selecting(_ selection: ClosedRange<Date>?, calendar: Calendar) -> MonthGrid {
        let selected = selection.map {
            calendar.startOfDay(for: $0.lowerBound)...calendar.startOfDay(for: $0.upperBound)
        }
        let days = days.map { day in
            Day(
                date: day.date,
                label: day.label,
                isInDisplayedMonth: day.isInDisplayedMonth,
                isToday: day.isToday,
                isSelectable: day.isSelectable,
                rangePosition: selected.flatMap { Self.position(of: day.date, in: $0) },
                mark: day.mark
            )
        }
        return MonthGrid(title: title, weekdaySymbols: weekdaySymbols, days: days)
    }

    /// The same month with several separate days selected, an extension, each drawn as a single
    /// day. Nothing is formatted.
    package func selecting(_ selection: DaySelection.Days, calendar: Calendar) -> MonthGrid {
        var selected = self
        for index in selected.days.indices {
            let isSelected =
                !selection.days.isEmpty && selection.contains(selected.days[index].date, calendar: calendar)
            selected.days[index].rangePosition = isSelected ? .single : nil
        }
        return selected
    }

    /// The same month without the days `canSelect` refuses, an extension, as `UICalendarView` asks
    /// its delegate `canSelectDate`. It is called once per day inside the allowed dates, with the
    /// day's first instant. A refused day that is selected stays selected, as on iOS.
    package func refusing(_ canSelect: (Date) -> Bool) -> MonthGrid {
        var refused = self
        for index in refused.days.indices where refused.days[index].isSelectable {
            refused.days[index].isSelectable = canSelect(refused.days[index].date)
        }
        return refused
    }

    /// The same month with each day's mark from `mark`, which is called once per day with the
    /// day's first instant, as `UICalendarView` asks its delegate. Nothing is formatted, and the
    /// selection is kept, so the view calls it again only when the app reloads its marks.
    package func marking(_ mark: (Date) -> Day.Mark?) -> MonthGrid {
        var marked = self
        for index in marked.days.indices { marked.days[index].mark = mark(marked.days[index].date) }
        return marked
    }

    /// The template of the title: the month and the year, with the era where years restart with
    /// each era.
    static func titleTemplate(_ calendar: Calendar) -> String {
        calendar.identifier == .japanese ? "GyMMM" : "yMMM"
    }

    /// Where the month and the year stand in the title of the month that holds `month`, as
    /// ranges of UTF-16 offsets, so each part can open its own list (#86). Each field of the
    /// title's pattern is formatted alone; `nil` when the parts do not make the title again.
    ///
    /// With `abbreviatingMonth`, a month that the pattern writes in full is written in the
    /// locale's short form, for a title that has no room for the full name (#160): the title
    /// returned is then that shorter one.
    package static func titleParts(
        of month: Date, calendar: Calendar, locale: Locale, abbreviatingMonth: Bool = false
    ) -> (title: String, month: NSRange, year: NSRange)? {
        var calendar = calendar
        calendar.locale = locale
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)
        let monthStart = calendar.dateInterval(of: .month, for: month)?.start ?? month
        formatter.setLocalizedDateFormatFromTemplate(titleTemplate(calendar))
        let title = formatter.string(from: monthStart)
        var text = ""
        var monthRange: NSRange?
        var yearRange: NSRange?
        for token in DatePatternToken.tokens(of: formatter.dateFormat) {
            let start = text.utf16.count
            switch token {
            case .literal(let literal): text += literal
            case .symbol(var symbol):
                if abbreviatingMonth, let letter = symbol.first, monthLetters.contains(letter) {
                    symbol = String(symbol.prefix(abbreviatedMonthLetters))
                }
                formatter.dateFormat = symbol
                text += formatter.string(from: monthStart)
                let range = NSRange(location: start, length: text.utf16.count - start)
                if let letter = symbol.first, monthLetters.contains(letter) {
                    monthRange = monthRange.map { NSUnionRange($0, range) } ?? range
                } else if let letter = symbol.first, yearLetters.contains(letter) {
                    yearRange = yearRange.map { NSUnionRange($0, range) } ?? range
                }
            }
        }
        guard abbreviatingMonth || text == title, let monthRange, let yearRange else { return nil }
        return (text, monthRange, yearRange)
    }

    private static let monthLetters = "ML"
    /// Three letters of a pattern write the short name of a month; four write the full one.
    private static let abbreviatedMonthLetters = 3
    /// The year and the era, which a year needs where years restart with each era.
    private static let yearLetters = "yYuUrG"

    private init(title: String, weekdaySymbols: [String], days: [Day]) {
        self.title = title
        self.weekdaySymbols = weekdaySymbols
        self.days = days
    }

    /// The native control shows at most two letters for a weekday and falls back to one.
    private static let longestShortSymbol = 2

    private static func position(of day: Date, in selected: ClosedRange<Date>) -> Day.RangePosition? {
        guard selected.contains(day) else { return nil }
        if selected.lowerBound == selected.upperBound { return .single }
        if day == selected.lowerBound { return .start }
        if day == selected.upperBound { return .end }
        return .middle
    }
}
