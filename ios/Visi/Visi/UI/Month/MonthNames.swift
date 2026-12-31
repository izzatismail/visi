import Foundation

/// Our own month names, so both apps show the same words whatever the phone provides.
enum MonthNames {
    static let resources: [LocalizedStringResource] = [
        "month_january",
        "month_february",
        "month_march",
        "month_april",
        "month_may",
        "month_june",
        "month_july",
        "month_august",
        "month_september",
        "month_october",
        "month_november",
        "month_december",
    ]

    /// `month` runs from 1 to 12.
    static func resource(for month: Int) -> LocalizedStringResource {
        resources[month - 1]
    }
}
