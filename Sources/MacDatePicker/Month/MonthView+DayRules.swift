import AppKit
import MacDatePickerKit

/// The extensions that ask the app about single days. Nothing here runs while no rule is set.
extension MonthView {
    /// The allowed dates joined with the app's rule, for the arrow keys.
    var availability: DayAvailability {
        // The month view lives on the main actor, where the keys arrive.
        DayAvailability(allowed: model.allowed) { day in MainActor.assumeIsolated { self.canSelect(day) } }
    }

    /// The app's answer for a day. A day is asked once: the answer is kept until another month is
    /// shown or the rules change, so a new selection asks nothing.
    private func canSelect(_ day: Date) -> Bool {
        if let kept = availableDays[day] { return kept }
        let answer = dayRules.canSelect?(day) ?? true
        availableDays[day] = answer
        return answer
    }

    /// The grid with the app's answers.
    func applyingDayRules(to fresh: MonthGrid) -> MonthGrid {
        if fresh.days.first?.date != grid.days.first?.date { forgetAnswers() }
        let refused = dayRules.canSelect == nil ? fresh : fresh.refusing(canSelect)
        guard let mark = dayRules.mark else { return refused }
        return refused.marking { day in
            if let kept = marks[day] { return kept?.kind }
            let answer = mark(day)
            marks[day] = .some(answer)
            return answer?.kind
        }
    }

    private func forgetAnswers() {
        availableDays.removeAll(keepingCapacity: true)
        marks.removeAll(keepingCapacity: true)
    }

    /// Asks the app again for the marks of the days named, and draws only those days again.
    func reloadMarks(for dates: [Date]) {
        let days = dates.map(model.calendar.startOfDay(for:))
        for day in days { marks[day] = nil }
        reloadGrid(redrawing: grid.days.indices.filter { days.contains(grid.days[$0].date) }.map(dayRect(at:)))
    }

    /// Asks the app again about every day shown.
    func reloadDayRules() {
        forgetAnswers()
        reloadGrid()
    }
}
