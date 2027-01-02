import Foundation
import VisiDomain

/// What reading a library.json gives. A rejection names the failed check and nothing from the file (PRI-3).
nonisolated enum LibraryRead: Equatable {
    case loaded(Library)
    case rejected(LibraryCheck)
}

/// A library that cannot be written: a value with no place in the format. It holds nothing of the user's (PRI-3).
nonisolated struct LibraryWriteError: Error {}

/// Reads and writes library.json (DATA-FORMAT.md). The caller reads the file, so a file that cannot be read is
/// not called damaged. `StrictJson` goes first and finds the version header, so a newer format is reported as
/// newer, whatever other keys it has.
nonisolated enum LibraryJson {
    private static let format = "visi-library"
    private static let version = 1

    static func read(_ data: Data, maxBytes: Int = StrictJson.maxBytes) -> LibraryRead {
        do {
            let report = try StrictJson.check(data, shape: .library, maxBytes: maxBytes)
            let written = report.version.flatMap { Int(String(decoding: $0, as: UTF8.self)) }
            guard let name = report.format, name.elementsEqual(format.utf8), let written, written >= version else {
                return .rejected(.fields)
            }
            guard written == version else { return .rejected(.version) }
            guard report.fitsShape else { return .rejected(.fields) }
            let readable = withoutExponents(report.zeroExponents, in: data)
            let library = try model(JSONDecoder().decode(LibraryDocument.self, from: readable))
            if let failure = LibraryChecks.firstFailure(library) { return .rejected(failure) }
            return .loaded(exactForm(library))
        } catch let check as LibraryCheck {
            return .rejected(check)
        } catch {
            // The decoder's errors can quote the file, so they go no further (PRI-3).
            return .rejected(.fields)
        }
    }

    // `JSONDecoder` refuses a zero such as 0e5, which the format accepts. A zero is the same without its exponent,
    // and spaces in its place leave the JSON as valid as it was.
    private static func withoutExponents(_ exponents: [Range<Int>], in data: Data) -> Data {
        guard !exponents.isEmpty else { return data }
        var copy = data
        copy.withUnsafeMutableBytes { bytes in
            for range in exponents {
                for offset in range { bytes[offset] = UInt8(ascii: " ") }
            }
        }
        return copy
    }

    /// The caller runs the checks first (ADR-003, rule 7).
    static func write(_ library: Library) throws -> Data {
        let document = try document(library)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        do {
            return try encoder.encode(document)
        } catch {
            // The encoder's error holds the value it could not write.
            throw LibraryWriteError()
        }
    }

    // MARK: Reading

    private static func required<Value>(_ value: Value?, or check: LibraryCheck = .fields) throws -> Value {
        guard let value else { throw check }
        return value
    }

    // Android holds these in 32 bits, so a larger one is a wrong value there and here.
    private static func wholeNumber(_ value: Int) throws -> Int {
        Int(try required(Int32(exactly: value)))
    }

    private static func model(_ document: LibraryDocument) throws -> Library {
        let reminders = document.settings.reminders
        let firstYear = try wholeNumber(document.firstYear)
        let time = try required(LibraryTimestamp.time(reminders.time), or: .reminderTime)
        return Library(
            firstYear: firstYear,
            settings: Settings(
                reminders: ReminderSettings(
                    midMonth: reminders.midMonth,
                    monthEnd: reminders.monthEnd,
                    firstNudge: reminders.firstNudge,
                    time: time
                ),
                widgetHidden: document.settings.widgetHidden
            ),
            months: try document.months.map(entry)
        )
    }

    private static func entry(_ document: MonthDocument) throws -> MonthEntry {
        MonthEntry(
            month: try required(LibraryTimestamp.month(document.month)),
            goal: document.goal.map {
                Goal(text: $0.text, category: $0.category.map(category), result: $0.result.map(result))
            },
            layout: layout(document.layout),
            photos: try document.photos.map {
                Photo(
                    id: $0.id,
                    file: $0.file,
                    width: try wholeNumber($0.width),
                    height: try wholeNumber($0.height),
                    crop: Crop(x: $0.crop.x, y: $0.crop.y, zoom: $0.crop.zoom)
                )
            },
            picks: Picks(single: document.picks.single, grid2: document.picks.grid2, grid3: document.picks.grid3),
            notes: try document.notes.map {
                Note(
                    id: $0.id,
                    date: try required(LibraryTimestamp.date($0.date)),
                    text: $0.text,
                    created: try required(LibraryTimestamp.moment($0.created))
                )
            }
        )
    }

    // MARK: Writing

    private static func document(_ library: Library) throws -> LibraryDocument {
        let reminders = library.settings.reminders
        return LibraryDocument(
            format: format,
            version: version,
            firstYear: library.firstYear,
            settings: SettingsDocument(
                reminders: RemindersDocument(
                    midMonth: reminders.midMonth,
                    monthEnd: reminders.monthEnd,
                    firstNudge: reminders.firstNudge,
                    time: LibraryTimestamp.text(reminders.time)
                ),
                widgetHidden: library.settings.widgetHidden
            ),
            months: try asStored(library.months).map(document)
        )
    }

    private static func document(_ month: MonthEntry) throws -> MonthDocument {
        MonthDocument(
            month: LibraryTimestamp.text(month.month),
            goal: month.goal.map {
                GoalDocument(text: $0.text, category: $0.category.map(name), result: $0.result.map(name))
            },
            layout: name(month.layout),
            photos: month.photos.map {
                let crop = rounded($0.crop)
                return PhotoDocument(
                    id: $0.id,
                    file: $0.file,
                    width: $0.width,
                    height: $0.height,
                    crop: CropDocument(x: crop.x, y: crop.y, zoom: crop.zoom)
                )
            },
            picks: PicksDocument(single: month.picks.single, grid2: month.picks.grid2, grid3: month.picks.grid3),
            notes: try month.notes.map {
                guard let created = LibraryTimestamp.text($0.created) else { throw LibraryWriteError() }
                return NoteDocument(id: $0.id, date: LibraryTimestamp.text($0.date), text: $0.text, created: created)
            }
        )
    }

    // MARK: Exact form

    /// `library` as it reads back after being written: empty months left out, months oldest first, crops with four
    /// decimals and moments in whole seconds. Only for a library that passed the checks: they judge a crop before
    /// it is rounded.
    static func exactForm(_ library: Library) -> Library {
        var result = library
        result.months = asStored(library.months).map { month in
            var month = month
            month.photos = month.photos.map { photo in
                var photo = photo
                photo.crop = rounded(photo.crop)
                return photo
            }
            month.notes = month.notes.map { note in
                var note = note
                note.created = Date(timeIntervalSince1970: note.created.timeIntervalSince1970.rounded(.down))
                return note
            }
            return month
        }
        return result
    }

    // A month with nothing in it is left out (DATA-FORMAT.md).
    private static func asStored(_ months: [MonthEntry]) -> [MonthEntry] {
        months.filter { !$0.isEmpty }
            .sorted { ($0.month.year, $0.month.month) < ($1.month.year, $1.month.month) }
    }

    // A crop is stored with four decimals.
    private static func rounded(_ crop: Crop) -> Crop {
        func fourDecimals(_ value: Double) -> Double { (value * 10_000).rounded() / 10_000 }
        return Crop(x: fourDecimals(crop.x), y: fourDecimals(crop.y), zoom: fourDecimals(crop.zoom))
    }

    // MARK: Names

    private static func category(_ name: CategoryName) -> VisiDomain.Category {
        switch name {
        case .health: .health
        case .career: .career
        case .money: .money
        case .family: .family
        case .learning: .learning
        case .travel: .travel
        case .personal: .personal
        case .other: .other
        }
    }

    private static func name(_ category: VisiDomain.Category) -> CategoryName {
        switch category {
        case .health: .health
        case .career: .career
        case .money: .money
        case .family: .family
        case .learning: .learning
        case .travel: .travel
        case .personal: .personal
        case .other: .other
        }
    }

    private static func result(_ name: ResultName) -> GoalResult {
        switch name {
        case .achieved: .achieved
        case .partly: .partly
        case .notYet: .notYet
        }
    }

    private static func name(_ result: GoalResult) -> ResultName {
        switch result {
        case .achieved: .achieved
        case .partly: .partly
        case .notYet: .notYet
        }
    }

    private static func layout(_ name: LayoutName) -> VisiDomain.Layout {
        switch name {
        case .single: .single
        case .grid2: .grid2
        case .grid3: .grid3
        }
    }

    private static func name(_ layout: VisiDomain.Layout) -> LayoutName {
        switch layout {
        case .single: .single
        case .grid2: .grid2
        case .grid3: .grid3
        }
    }
}
