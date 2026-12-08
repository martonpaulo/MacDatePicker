import AppKit
import MacDatePicker
import SwiftUI

extension DemoData {
    static let formats = [
        MacDatePickerFieldFormat(leadingZeros: true, weekday: .abbreviated),
        MacDatePickerFieldFormat(hourCycle: .twelveHour),
        MacDatePickerFieldFormat(hourCycle: .twentyFourHour),
        MacDatePickerFieldFormat(showsYearAlone: true),
    ]

    /// A star under the first day of a month and a dot under the days of the weekend.
    static func mark(for day: Date, in calendar: Calendar) -> MacDatePickerMark? {
        if calendar.component(.day, from: day) == 1 {
            return NSImage(systemSymbolName: "star.fill", accessibilityDescription: nil).map {
                .image($0, color: .systemOrange)
            }
        }
        return calendar.isDateInWeekend(day) ? .dot() : nil
    }
}

extension DemoSection {
    static let calendarRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.minuteInterval,
            appKit: { cells in
                let interval: Extend = { $0.minuteInterval = DemoData.minuteInterval }
                let clock: Configure = {
                    $0.datePickerStyle = .clockAndCalendar
                    $0.datePickerElements = .hourMinute
                }
                return DemoPair(
                    native: nil,
                    mac: AppKitCells.column([cells.mac(extend: interval), cells.mac(clock, extend: interval)]))
            },
            swiftUI: {
                $0.macOnly(.hourAndMinute) { picker in
                    VStack(alignment: .leading) {
                        picker.macDatePickerStyle(.stepperField)
                        picker.macDatePickerStyle(.graphical)
                    }
                    .macDatePickerMinuteInterval(DemoData.minuteInterval)
                }
            }),
        DemoRow(
            title: DemoText.Row.unavailableDates, note: DemoText.Note.unavailableDates,
            appKit: { cells in
                let calendar = cells.settings.calendar
                return cells.macOnly(AppKitCells.graphicalDate) {
                    $0.canSelectDate = { !calendar.isDateInWeekend($0) }
                }
            },
            swiftUI: { cells in
                let calendar = cells.settings.calendar
                return cells.macOnly(.date) {
                    $0.macDatePickerStyle(.graphical)
                        .macDatePickerSelectableDates { !calendar.isDateInWeekend($0) }
                }
            }),
        DemoRow(
            title: DemoText.Row.dayMarks, note: DemoText.Note.dayMarks,
            appKit: { cells in
                let calendar = cells.settings.calendar
                return cells.macOnly(AppKitCells.graphicalDate) {
                    $0.dayMark = { DemoData.mark(for: $0, in: calendar) }
                }
            },
            swiftUI: { cells in
                let calendar = cells.settings.calendar
                return cells.macOnly(.date) {
                    $0.macDatePickerStyle(.graphical)
                        .macDatePickerDayMarks { DemoData.mark(for: $0, in: calendar) }
                }
            }),
        DemoRow(
            title: DemoText.Row.monthYearJump, note: DemoText.Note.monthYearJump,
            appKit: { $0.macOnly(AppKitCells.graphicalDate) { $0.allowsMonthYearJump = true } },
            swiftUI: { $0.macOnly(.date) { $0.macDatePickerStyle(.graphical).macDatePickerMonthYearJump() } }),
    ]

    static let fieldRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.duration, note: DemoText.Note.duration,
            appKit: {
                $0.macOnly {
                    $0.selectionKind = .duration
                    $0.duration = DemoData.duration
                }
            },
            swiftUI: {
                $0.macOnly(value: DemoData.duration) { MacDatePicker(duration: $0) { SwiftUICells.label } }
            }),
        DemoRow(
            title: DemoText.Row.fieldFormat, note: DemoText.Note.fieldFormat,
            appKit: { cells in
                let fields = DemoData.formats.map { format in cells.mac(extend: { $0.fieldFormat = format }) }
                return DemoPair(native: nil, mac: AppKitCells.column(fields))
            },
            swiftUI: {
                $0.macOnly { picker in
                    VStack(alignment: .leading) {
                        ForEach(DemoData.formats, id: \.self) {
                            picker.macDatePickerStyle(.stepperField).macDatePickerFieldFormat($0)
                        }
                    }
                }
            }),
        DemoRow(
            title: DemoText.Row.seconds,
            appKit: { cells in
                let field: Configure = {
                    $0.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
                }
                let clock: Configure = {
                    $0.datePickerStyle = .clockAndCalendar
                    $0.datePickerElements = .hourMinuteSecond
                }
                return DemoPair(
                    native: AppKitCells.column([cells.native(field), cells.native(clock)]),
                    mac: AppKitCells.column([cells.mac(field), cells.mac(clock)]))
            },
            swiftUI: {
                $0.macOnly(.hourAndMinute) { picker in
                    VStack(alignment: .leading) {
                        picker.macDatePickerStyle(.stepperField)
                        picker.macDatePickerStyle(.graphical)
                    }
                    .macDatePickerSeconds()
                }
            }),
        DemoRow(
            title: DemoText.Row.copyAndPaste, note: DemoText.Note.copyAndPaste,
            appKit: { cells in
                let texts = [DemoData.pasteText, DemoText.Control.notADate].map { NSTextField(string: $0) }
                return DemoPair(
                    native: cells.native(AppKitCells.field),
                    mac: AppKitCells.column([cells.mac(AppKitCells.field)] + texts))
            },
            swiftUI: { $0.both(native: { $0.datePickerStyle(.field) }, mac: { $0.macDatePickerStyle(.field) }) }),
        DemoRow(
            title: DemoText.Row.undo, note: DemoText.Note.undo,
            appKit: { $0.macOnly(AppKitCells.field) { $0.allowsUndo = true } },
            swiftUI: { $0.macOnly { $0.macDatePickerUndo() } }),
        DemoRow(
            title: DemoText.Row.selectedElement, note: DemoText.Note.selectedElement,
            appKit: { DemoPair(native: nil, mac: SelectedElementCell.view($0)) },
            swiftUI: { DemoPair(native: nil, mac: $0.cell(SelectedElementDemo())) }),
    ]

    static let lookRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.noBezel,
            appKit: { $0.both { $0.isBezeled = false } },
            swiftUI: { $0.macOnly { $0.macDatePickerBezeled(false) } }),
        DemoRow(
            title: DemoText.Row.border,
            appKit: {
                $0.both {
                    $0.isBezeled = false
                    $0.isBordered = true
                }
            },
            swiftUI: { $0.macOnly { $0.macDatePickerBezeled(false).macDatePickerBordered() } }),
        DemoRow(
            title: DemoText.Row.background,
            appKit: {
                $0.both {
                    $0.isBezeled = false
                    $0.drawsBackground = true
                    $0.backgroundColor = .systemYellow
                }
            },
            swiftUI: { $0.macOnly { $0.macDatePickerBezeled(false).macDatePickerBackground(.yellow) } }),
        DemoRow(
            title: DemoText.Row.textColor,
            appKit: { $0.both { $0.textColor = .systemRed } },
            swiftUI: { $0.macOnly { $0.macDatePickerTextColor(.red) } }),
        DemoRow(
            title: DemoText.Row.tint,
            appKit: { cells in
                let tint: Extend = { $0.tintColor = .systemOrange }
                return DemoPair(
                    native: nil,
                    mac: AppKitCells.column([
                        cells.mac(extend: tint), cells.mac(AppKitCells.graphicalDate, extend: tint),
                    ]))
            },
            swiftUI: {
                $0.both(
                    .date, native: { $0.datePickerStyle(.graphical).tint(.orange) },
                    mac: { $0.macDatePickerStyle(.graphical).tint(.orange) })
            }),
    ]
}
