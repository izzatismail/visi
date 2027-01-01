import Foundation
import VisiDomain

/// The text of dates and times in library.json. Each is matched byte by byte against its exact form, so nothing may
/// follow it. The calendar is the proleptic Gregorian one, as on Android: Foundation's changes to the Julian
/// calendar before 1582.
nonisolated enum LibraryTimestamp {
    static func month(_ text: String) -> CalendarMonth? {
        guard let parts = numbers(in: text, like: "0000-00"), (1...12).contains(parts[1]) else { return nil }
        return CalendarMonth(year: parts[0], month: parts[1])
    }

    static func date(_ text: String) -> LocalDate? {
        guard let parts = numbers(in: text, like: "0000-00-00") else { return nil }
        return LocalDate(year: parts[0], month: parts[1], day: parts[2])
    }

    static func time(_ text: String) -> LocalTime? {
        guard let parts = numbers(in: text, like: "00:00") else { return nil }
        return LocalTime(hour: parts[0], minute: parts[1])
    }

    static func moment(_ text: String) -> Date? {
        guard let parts = numbers(in: text, like: "0000-00-00T00:00:00Z"),
            let day = LocalDate(year: parts[0], month: parts[1], day: parts[2]),
            parts[3] <= 23, parts[4] <= 59, parts[5] <= 59
        else { return nil }
        let seconds = daysSince1970(day) * 86_400 + parts[3] * 3_600 + parts[4] * 60 + parts[5]
        return Date(timeIntervalSince1970: TimeInterval(seconds))
    }

    static func text(_ month: CalendarMonth) -> String {
        "\(padded(month.year, 4))-\(padded(month.month, 2))"
    }

    static func text(_ date: LocalDate) -> String {
        "\(padded(date.year, 4))-\(padded(date.month, 2))-\(padded(date.day, 2))"
    }

    static func text(_ time: LocalTime) -> String {
        "\(padded(time.hour, 2)):\(padded(time.minute, 2))"
    }

    /// In whole seconds, dropping any fraction. Nil for a moment outside the years 0000 to 9999.
    static func text(_ moment: Date) -> String? {
        guard let seconds = Int(exactly: moment.timeIntervalSince1970.rounded(.down)) else { return nil }
        let secondOfDay = (seconds % 86_400 + 86_400) % 86_400
        guard let day = date(daysSince1970: (seconds - secondOfDay) / 86_400), (0...9999).contains(day.year)
        else { return nil }
        let time = [secondOfDay / 3_600, secondOfDay / 60 % 60, secondOfDay % 60].map { padded($0, 2) }
        return "\(text(day))T\(time.joined(separator: ":"))Z"
    }

    /// The runs of digits in `text`, when it has exactly the form of `pattern`, where 0 stands for any digit.
    private static func numbers(in text: String, like pattern: String) -> [Int]? {
        guard text.utf8.count == pattern.utf8.count else { return nil }
        var numbers: [Int] = []
        var inNumber = false
        for (byte, expected) in zip(text.utf8, pattern.utf8) {
            if expected == UInt8(ascii: "0") {
                guard (UInt8(ascii: "0")...UInt8(ascii: "9")) ~= byte else { return nil }
                if !inNumber { numbers.append(0) }
                numbers[numbers.count - 1] = numbers[numbers.count - 1] * 10 + Int(byte - UInt8(ascii: "0"))
                inNumber = true
            } else {
                guard byte == expected else { return nil }
                inNumber = false
            }
        }
        return numbers
    }

    private static func padded(_ value: Int, _ width: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    // The two conversions count in 400-year eras of 146097 days, with years that start in March.
    private static func daysSince1970(_ date: LocalDate) -> Int {
        let year = date.month <= 2 ? date.year - 1 : date.year
        let era = (year >= 0 ? year : year - 399) / 400
        let yearOfEra = year - era * 400
        let dayOfYear = (153 * ((date.month + 9) % 12) + 2) / 5 + date.day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    private static func date(daysSince1970 days: Int) -> LocalDate? {
        let shifted = days + 719_468
        let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1_460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shiftedMonth = (5 * dayOfYear + 2) / 153
        let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
        return LocalDate(
            year: yearOfEra + era * 400 + (month <= 2 ? 1 : 0),
            month: month,
            day: dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
        )
    }
}
