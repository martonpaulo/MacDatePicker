import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The title of the month keeps clear of the navigation controls, in one font: it is the first
/// form that fits its row, from the month in full, to the locale's short month name, to that
/// without the era, and a title with no form that fits is cut with an ellipsis
/// ([#160](https://github.com/martonpaulo/MacDatePicker/issues/160),
/// [#161](https://github.com/martonpaulo/MacDatePicker/issues/161)).
@Suite struct MonthTitleFitTests {
    /// What a title is drawn as: one of its forms, or the narrowest one cut.
    enum Step: String, CaseIterable {
        case full
        case shortMonth
        case shortMonthWithoutEra
        case cut

        init(_ shown: MonthView.ShownTitle) {
            switch shown.form {
            case _ where shown.isCut: self = .cut
            case .full: self = .full
            case .shortMonth: self = .shortMonth
            case .shortMonthWithoutEra: self = .shortMonthWithoutEra
            }
        }
    }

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

    /// Reads the twelve months of 2026 in each locale: the title and its symbol are clear of the
    /// controls and inside the month, and the form drawn is narrower than each form before it.
    /// - Returns: How many titles are drawn as each step.
    private static func sweep(_ locales: [String], _ calendar: Calendar.Identifier) -> [Step: Int] {
        let symbol = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth
        let font = PickerStyle.Font.title
        var counts: [Step: Int] = [:]
        for locale in locales {
            for number in 1...12 {
                let view = month(locale, calendar, month: number)
                let controls = MonthNavigationControl.allCases.map(view.navigationRect)
                let shown = view.shownTitle
                let step = Step(shown)
                let title = "\(locale) \(view.grid.title) → \(shown.text)"
                counts[step, default: 0] += 1
                for jumps in [false, true] {
                    view.model.jumps = jumps
                    let drawn = view.titleRect.insetBy(dx: -symbol, dy: 0)

                    #expect(view.shownTitle == shown, "\(title)")
                    #expect(!controls.contains { $0.intersects(drawn) }, "\(title)")
                    #expect(view.bounds.contains(view.titleRect) && view.bounds.contains(view.jumpRect), "\(title)")
                    #expect(!controls.contains { $0.intersects(view.jumpRect) }, "\(title)")
                    // Assistive technology keeps the full title.
                    #expect(view.accessibilityLabel() == view.grid.title)
                    // Only a cut title has no parts for the jump.
                    #expect((view.jumpParts == nil) == (step == .cut), "\(title)")
                }
                #expect(!shown.text.isEmpty && shown.text.hasSuffix("\u{2026}") == (step == .cut), "\(title)")
                guard step != .full else { continue }
                // A narrower form is drawn only where each wider one has no room.
                let wider: [MonthGrid.TitleForm] = step == .shortMonth ? [.full] : [.full, .shortMonth]
                for form in wider {
                    let text = MonthGrid.titleParts(
                        of: view.model.displayedMonth, calendar: view.model.calendar, locale: view.model.locale,
                        form: form)?.title
                    #expect(view.width(of: text ?? view.grid.title, font: font) > view.titleRect.width, "\(title)")
                }
            }
        }
        return counts
    }

    /// Writes one line of counts for a calendar, as the speed tests write their times.
    private static func report(_ counts: [Step: Int], _ calendar: Calendar.Identifier) {
        let steps = Step.allCases.map { "\($0.rawValue) \(counts[$0, default: 0])" }.joined(separator: ", ")
        FileHandle.standardError.write(Data("title steps: \(calendar): \(steps)\n".utf8))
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
        let counts = Self.sweep(locales, calendar)
        Self.report(counts, calendar)

        #expect(counts.values.reduce(0, +) == locales.count * 12)
        #expect(counts[.full, default: 0] > 0)
        // The Gregorian title has no era to drop; the other calendars with an era have such titles.
        let dropsAnEra = calendar != .gregorian && calendar != .chinese
        #expect((counts[.shortMonthWithoutEra, default: 0] > 0) == dropsAnEra)
    }

    /// Every locale Foundation lists, in eleven calendars: minutes, so only when asked for, with
    /// `MDP_TITLE_SWEEP=1`. It prints one line of counts for each calendar.
    @Test(
        .enabled(if: ProcessInfo.processInfo.environment["MDP_TITLE_SWEEP"] != nil),
        arguments: [
            Calendar.Identifier.gregorian, .japanese, .buddhist, .chinese, .persian, .hebrew, .islamicUmmAlQura,
            .republicOfChina, .coptic, .indian, .ethiopicAmeteMihret,
        ])
    func everyLocaleKeepsItsTitleClearOfTheControls(calendar: Calendar.Identifier) {
        Self.report(Self.sweep(Locale.availableIdentifiers.sorted(), calendar), calendar)
    }

    /// The month is written in full where it fits, as on the iPhone and the iPad. Of the English
    /// months only September has no room, by 2.5 points: it takes its short name.
    @Test func aTitleThatFitsWritesTheMonthInFull() {
        let december = Self.month("en_US", month: 12)
        #expect(december.grid.title == "December 2026")
        #expect(december.shownTitle == MonthView.ShownTitle(text: "December 2026", form: .full))

        let titles = (1...12).map { Self.month("en_US", month: $0).shownTitle }
        #expect(titles.filter { $0.form != .full } == [MonthView.ShownTitle(text: "Sep 2026", form: .shortMonth)])
    }

    /// The Slovak September has no room in full: its short name is drawn, and each part of the
    /// jump still has the words of the full title.
    @Test func aFullMonthNameWithNoRoomBecomesTheShortOne() throws {
        let view = Self.month("sk_SK")
        view.model.jumps = true
        let parts = try #require(view.jumpParts)

        #expect(view.grid.title == "september 2026")
        #expect(view.shownTitle == MonthView.ShownTitle(text: "sep 2026", form: .shortMonth))
        #expect(parts.monthText == "september" && parts.yearText == "2026")
        #expect(parts.month.width < view.width(of: "september", font: PickerStyle.Font.title))
        #expect(view.accessibilityLabel() == "september 2026")
    }

    /// A title with no room for its short month and its era loses the era: the Buddhist calendar
    /// in Silesian and the Japanese one in Low German. The era stays in the words of the jump's
    /// year, in the list of years and in what assistive technology reads.
    @Test(arguments: [("szl_PL", Calendar.Identifier.buddhist, "BE"), ("nds_DE", .japanese, "Reiwa")])
    func aTitleWithNoRoomForItsEraDropsIt(locale: String, calendar: Calendar.Identifier, era: String) throws {
        let view = Self.month(locale, calendar)
        view.model.jumps = true
        let shown = view.shownTitle
        let parts = try #require(view.jumpParts)
        let short = try #require(
            MonthGrid.titleParts(
                of: view.model.displayedMonth, calendar: view.model.calendar, locale: view.model.locale,
                form: .shortMonth))

        #expect(shown.form == .shortMonthWithoutEra && !shown.isCut)
        #expect(view.grid.title.contains(era) && short.title.contains(era) && !shown.text.contains(era))
        #expect(parts.yearText.contains(era) && !parts.monthText.contains(era))
        #expect(view.yearMenu().items.first { $0.state == .on }?.title.contains(era) == true)
        #expect(view.accessibilityLabel() == view.grid.title)
        // The parts are where the shorter text is drawn.
        #expect(view.titleRect.insetBy(dx: -0.01, dy: 0).contains(parts.month.union(parts.year)))
    }

    /// The Persian calendar in Russian has a long month and a long era: without the era the
    /// title still has no room, so that form is cut, and the whole of it opens one menu, named in
    /// full for assistive technology.
    @Test func aTitleWithNoFormThatFitsIsCutWithAnEllipsis() throws {
        let view = Self.month("ru_RU", .persian)
        view.model.jumps = true
        let shown = view.shownTitle
        let withoutEra = try #require(
            MonthGrid.titleParts(
                of: view.model.displayedMonth, calendar: view.model.calendar, locale: view.model.locale,
                form: .shortMonthWithoutEra))
        let buttons = (view.accessibilityChildren() as? [NSAccessibilityElement] ?? []).suffix(1)

        #expect(shown.isCut && shown.form == .shortMonthWithoutEra && shown.text.hasSuffix("\u{2026}"))
        #expect(withoutEra.title.hasPrefix(shown.text.dropLast().trimmingCharacters(in: .whitespaces)))
        #expect(view.grid.title.count > withoutEra.title.count)
        #expect(view.jumpParts == nil)
        #expect(buttons.map { $0.accessibilityRole() } == [.menuButton])
        #expect(buttons.map { $0.accessibilityLabel() } == [view.grid.title])
    }
}
