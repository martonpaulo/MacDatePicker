import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct CountdownDurationTests {
    @Test func theDefaultIsZero() {
        let duration = CountdownDuration()

        #expect(duration.seconds == 0)
        #expect(duration.hours == 0)
        #expect(duration.minutes == 0)
    }

    @Test func theDurationSplitsIntoHoursAndMinutes() {
        let duration = CountdownDuration(seconds: 5_400)

        #expect(duration.hours == 1)
        #expect(duration.minutes == 30)
    }

    @Test func theDurationStaysFromZeroToTwentyThreeHoursFiftyNineMinutes() {
        #expect(CountdownDuration(seconds: -60).seconds == 0)
        #expect(CountdownDuration(seconds: 86_400).seconds == 86_340)
        #expect(CountdownDuration(seconds: .infinity).seconds == 86_340)
        #expect(CountdownDuration(seconds: .nan).seconds == 0)
        #expect(CountdownDuration.longest == 86_340)
    }

    @Test func secondsAndMinutesOffTheIntervalAreDropped() {
        #expect(CountdownDuration(seconds: 125).seconds == 120)
        #expect(CountdownDuration(seconds: 1_020, interval: MinuteInterval(5)).seconds == 900)
    }

    @Test func theHourWrapsAndKeepsTheMinutes() {
        let late = CountdownDuration(seconds: 23 * 3_600 + 45 * 60)

        #expect(late.stepping(hours: .up).seconds == 45 * 60)
        #expect(CountdownDuration(seconds: 45 * 60).stepping(hours: .down) == late)
    }

    @Test func theMinutesStepByTheIntervalAndWrapInsideTheHour() {
        let duration = CountdownDuration(seconds: 3_600 + 55 * 60, interval: MinuteInterval(5))

        #expect(duration.stepping(minutes: .up).seconds == 3_600)
        #expect(duration.stepping(minutes: .down).minutes == 50)
        #expect(CountdownDuration(seconds: 60).stepping(minutes: .down).seconds == 0)
    }
}
