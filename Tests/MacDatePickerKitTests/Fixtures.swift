import Foundation

/// The calendars, time zones and instants the date rules' tests share. Every value is synthetic.
enum Fixtures {
    static let newYork = TimeZone(identifier: "America/New_York") ?? .gmt
    static let tokyo = TimeZone(identifier: "Asia/Tokyo") ?? .gmt
    /// Two zones whose spring change is at midnight, so the day of the change has no 00:00.
    static let beirut = TimeZone(identifier: "Asia/Beirut") ?? .gmt
    static let azores = TimeZone(identifier: "Atlantic/Azores") ?? .gmt

    static func calendar(_ identifier: Calendar.Identifier = .gregorian, timeZone: TimeZone = .gmt) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = timeZone
        return calendar
    }

    /// A Gregorian instant in the time zone, UTC by default.
    static func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 0,
        _ minute: Int = 0,
        _ second: Int = 0,
        in timeZone: TimeZone = .gmt
    ) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return calendar(timeZone: timeZone).date(from: components) ?? .distantPast
    }

    /// The first instant of a month of a non-Gregorian calendar, in UTC.
    static func month(_ identifier: Calendar.Identifier, era: Int? = nil, year: Int, month: Int) -> Date {
        let components = DateComponents(era: era, year: year, month: month, day: 1)
        return calendar(identifier).date(from: components) ?? .distantPast
    }
}
