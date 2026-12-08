import AppKit
import MacDatePicker
import SwiftUI

/// A style of the demo's own on `DatePicker`: the label above the graphical style.
struct DemoNativeStyle: DatePickerStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label.font(.headline)
            DatePicker(selection: configuration.$selection, displayedComponents: configuration.displayedComponents) {
                EmptyView()
            }
            .datePickerStyle(.graphical)
        }
    }
}

/// The same style on `MacDatePicker`.
struct DemoMacStyle: MacDatePickerStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label.font(.headline)
            MacGraphicalDatePickerStyle().makeBody(configuration: configuration)
        }
    }
}

extension DemoSection {
    static let styleRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.field,
            appKit: { $0.both(AppKitCells.field) },
            swiftUI: { $0.both(native: { $0.datePickerStyle(.field) }, mac: { $0.macDatePickerStyle(.field) }) }),
        DemoRow(
            title: DemoText.Row.stepperField,
            appKit: { $0.both { $0.datePickerStyle = .textFieldAndStepper } },
            swiftUI: {
                $0.both(
                    native: { $0.datePickerStyle(.stepperField) }, mac: { $0.macDatePickerStyle(.stepperField) })
            }),
        DemoRow(
            title: DemoText.Row.compact, note: DemoText.Note.compact,
            appKit: {
                $0.both {
                    $0.datePickerStyle = .textFieldAndStepper
                    $0.presentsCalendarOverlay = true
                }
            },
            swiftUI: {
                $0.both(native: { $0.datePickerStyle(.compact) }, mac: { $0.macDatePickerStyle(.compact) })
            }),
        DemoRow(
            title: DemoText.Row.graphical,
            appKit: { $0.both { $0.datePickerStyle = .clockAndCalendar } },
            swiftUI: {
                $0.both(native: { $0.datePickerStyle(.graphical) }, mac: { $0.macDatePickerStyle(.graphical) })
            }),
        DemoRow(
            title: DemoText.Row.customStyle,
            appKit: { _ in DemoPair() },
            swiftUI: {
                $0.both(
                    .date, native: { $0.datePickerStyle(DemoNativeStyle()) },
                    mac: { $0.macDatePickerStyle(DemoMacStyle()) })
            }),
    ]

    static let selectionRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.range,
            appKit: { cells in
                cells.both {
                    AppKitCells.graphicalDate($0)
                    $0.datePickerMode = .range
                    $0.timeInterval = DemoData.week(in: cells.settings.calendar)
                }
            },
            swiftUI: { _ in DemoPair() }),
        DemoRow(
            title: DemoText.Row.limits,
            appKit: { cells in
                let month = DemoData.month(in: cells.settings.calendar)
                return cells.both {
                    AppKitCells.graphicalDate($0)
                    $0.minDate = month.lowerBound
                    $0.maxDate = month.upperBound
                }
            },
            swiftUI: {
                $0.both(
                    .date, in: DemoData.month(in: $0.settings.calendar),
                    native: { $0.datePickerStyle(.graphical) }, mac: { $0.macDatePickerStyle(.graphical) })
            }),
        DemoRow(
            title: DemoText.Row.emptyValue, note: DemoText.Note.emptyValue,
            appKit: {
                $0.macOnly({
                    $0.datePickerStyle = .textField
                    $0.presentsCalendarOverlay = true
                }) {
                    $0.selectionKind = .optionalDate
                    $0.selectedDate = nil
                }
            },
            swiftUI: {
                $0.macOnly(value: Date?.none) {
                    MacDatePicker(selection: $0) { SwiftUICells.label }.macDatePickerStyle(.compact)
                }
            }),
        DemoRow(
            title: DemoText.Row.dateDeselection, note: DemoText.Note.dateDeselection,
            appKit: {
                $0.macOnly(AppKitCells.graphicalDate) {
                    $0.selectionKind = .optionalDate
                    $0.allowsDeselectingDate = true
                }
            },
            swiftUI: {
                $0.macOnly(value: Date?.some(DemoData.date)) {
                    MacDatePicker(selection: $0, displayedComponents: .date) { SwiftUICells.label }
                        .macDatePickerStyle(.graphical)
                        .macDatePickerDateDeselection()
                }
            }),
        DemoRow(
            title: DemoText.Row.multipleDates, note: DemoText.Note.multipleDates,
            appKit: { cells in
                cells.macOnly(AppKitCells.graphicalDate) {
                    $0.selectionKind = .multipleDates
                    $0.selectedDates = DemoData.days(in: cells.settings.calendar)
                }
            },
            swiftUI: {
                $0.macOnly(value: DemoData.days(in: $0.settings.calendar)) {
                    MacMultiDatePicker(selection: $0) { SwiftUICells.label }
                }
            }),
        DemoRow(
            title: DemoText.Row.week,
            appKit: { $0.macOnly(AppKitCells.graphicalDate) { $0.selectionKind = .weekOfYear } },
            swiftUI: {
                $0.macOnly(value: DemoData.weekOfYear(in: $0.settings.calendar)) {
                    MacDatePicker(weekOfYear: $0) { SwiftUICells.label }
                }
            }),
    ]
}
