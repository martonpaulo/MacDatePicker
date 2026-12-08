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
        if fresh.days.first?.date != grid.days.first?.date { availableDays.removeAll(keepingCapacity: true) }
        return fresh.refusing(canSelect)
    }

    /// Asks the app again about every day shown.
    func reloadDayRules() {
        availableDays.removeAll(keepingCapacity: true)
        reloadGrid()
    }
}
