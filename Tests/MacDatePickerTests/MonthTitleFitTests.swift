import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The title of the month keeps clear of the navigation controls: where the full title has no
/// room, the month takes the locale's short name, and a title still too long is cut with an
/// ellipsis, in the same font ([#160](https://github.com/martonpaulo/MacDatePicker/issues/160)).
@Suite struct MonthTitleFitTests {
    private static func month(
        _ locale: String, _ identifier: Calendar.Identifier = .gregorian, month: Int = 9
    ) -> MonthView {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = .gmt
        let day = FieldHarness.date(2026, month, 15)
        let view = MonthView(
            model: MonthView.Model(
                displayedMonth: day, selection: day...day, today: day, allowed: nil, calendar: calendar,
                locale: Locale(identifier: locale)))
        view.frame = CGRect(origin: .zero, size: view.intrinsicContentSize)
        return view
    }

    /// The languages whose titles reached the controls in a sweep of every locale, with common
    /// ones, in the calendars with the longest titles.
    @Test(arguments: [Calendar.Identifier.gregorian, .japanese, .chinese, .persian, .buddhist, .hebrew])
    func theTitleWithItsSymbolNeverReachesTheControls(calendar: Calendar.Identifier) {
        let locales = [
            "sk_SK", "nds_DE", "mn_MN", "yo_NG", "oc_FR", "yi", "ckb_IQ", "lij_IT", "szl_PL", "ak_GH", "eu_ES",
            "cs_CZ", "en_US", "pt_BR", "de_DE", "ru_RU", "fi_FI", "ar", "ja_JP", "fr_FR", "he_IL", "fa_IR", "hu_HU",
            "my_MM", "ne_NP", "km_KH",
        ]
        let symbol = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth
        for locale in locales {
            for number in 1...12 {
                let view = Self.month(locale, calendar, month: number)
                let controls = MonthNavigationControl.allCases.map(view.navigationRect)
                for jumps in [false, true] {
                    view.model.jumps = jumps
                    let drawn = view.titleRect.insetBy(dx: -symbol, dy: 0)
                    let title = "\(locale) \(view.grid.title) → \(view.shownTitle.text)"

                    #expect(!controls.contains { $0.intersects(drawn) }, "\(title)")
                    #expect(view.bounds.contains(view.titleRect) && view.bounds.contains(view.jumpRect), "\(title)")
                    #expect(!controls.contains { $0.intersects(view.jumpRect) }, "\(title)")
                    #expect(!view.shownTitle.text.isEmpty)
                    // Assistive technology keeps the full title.
                    #expect(view.accessibilityLabel() == view.grid.title)
                }
            }
        }
    }

    @Test func aTitleThatFitsIsDrawnInFull() {
        let view = Self.month("en_US")
        #expect(view.shownTitle == MonthView.ShownTitle(text: "Sep 2026", form: .full))
    }

    /// The Slovak September is written in full and has no room: its short name is drawn, and
    /// each part of the jump still has the words of the full title.
    @Test func aFullMonthNameWithNoRoomBecomesTheShortOne() throws {
        let view = Self.month("sk_SK")
        view.model.jumps = true
        let shown = view.shownTitle
        let parts = try #require(view.jumpParts)

        #expect(view.grid.title == "september 2026")
        #expect(shown.form == .shortMonth && shown.text.count < view.grid.title.count && shown.text.hasSuffix("2026"))
        #expect(parts.monthText == "september" && parts.yearText == "2026")
        #expect(parts.month.width < view.width(of: "september", font: PickerStyle.Font.title))
        #expect(view.accessibilityLabel() == "september 2026")
    }

    /// The Persian calendar in Russian has a long era after a short month: the title is cut,
    /// and the whole of it opens one menu, named in full for assistive technology.
    @Test func aTitleStillTooLongIsCutWithAnEllipsis() throws {
        let view = Self.month("ru_RU", .persian)
        view.model.jumps = true
        let shown = view.shownTitle
        let buttons = (view.accessibilityChildren() as? [NSAccessibilityElement] ?? []).suffix(1)

        #expect(shown.form == .cut && shown.text.hasSuffix("\u{2026}"))
        #expect(view.grid.title.hasPrefix(shown.text.dropLast().trimmingCharacters(in: .whitespaces)))
        #expect(view.jumpParts == nil)
        #expect(buttons.map { $0.accessibilityRole() } == [.menuButton])
        #expect(buttons.map { $0.accessibilityLabel() } == [view.grid.title])
    }
}
