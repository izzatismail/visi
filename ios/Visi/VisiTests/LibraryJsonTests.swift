import Foundation
import Testing
import VisiDomain

@testable import Visi

struct LibraryJsonTests {
    private let secret = "Private words"

    private func library(
        goal: Goal?,
        notes: [Note] = [],
        crop: Crop = Crop(x: 0.5, y: 0.5, zoom: 1),
        months: [CalendarMonth] = [CalendarMonth(year: 2026, month: 3)]
    ) throws -> Library {
        let time = try #require(LocalTime(hour: 8, minute: 5))
        return Library(
            firstYear: 2026,
            settings: Settings(
                reminders: ReminderSettings(midMonth: true, monthEnd: true, firstNudge: true, time: time),
                widgetHidden: false
            ),
            months: months.map {
                MonthEntry(
                    month: $0,
                    goal: goal,
                    layout: .single,
                    photos: [
                        Photo(id: "p", file: String(repeating: "a", count: 64), width: 20, height: 10, crop: crop)
                    ],
                    picks: Picks(single: nil, grid2: [], grid3: []),
                    notes: notes
                )
            }
        )
    }

    private func written(_ library: Library) throws -> String {
        try #require(String(data: LibraryJson.write(library), encoding: .utf8))
    }

    private func read(_ text: String) -> LibraryRead {
        LibraryJson.read(Data(text.utf8))
    }

    private func note(_ created: Date) throws -> Note {
        let date = try #require(LocalDate(year: 2026, month: 3, day: 1))
        return Note(id: "n", date: date, text: "x", created: created)
    }

    @Test func whatIsAbsentIsLeftOutAndEmptyListsAreWritten() throws {
        let text = try written(library(goal: nil))
        #expect(!text.contains("goal"))
        #expect(!text.contains("null"))
        #expect(!text.contains(#""single":"#))
        #expect(text.contains(#""picks":{"grid2":[],"grid3":[]}"#))
        #expect(text.contains(#""notes":[]"#))
        #expect(text.contains(#""time":"08:05""#))
    }

    @Test func aCropIsWrittenWithFourDecimalsAndATimeInWholeSeconds() throws {
        let created = Date(timeIntervalSince1970: 1_772_326_923.999)
        let note = try note(created)
        let text = try written(
            library(goal: nil, notes: [note], crop: Crop(x: 1.0 / 3, y: 2.0 / 3, zoom: 1.23456)))
        #expect(text.contains(#""crop":{"x":0.3333,"y":0.6667,"zoom":1.2346}"#))
        #expect(text.contains(#""created":"2026-03-01T01:02:03Z""#))
    }

    @Test func monthsAreWrittenOldestFirst() throws {
        let months = [CalendarMonth(year: 2027, month: 1), CalendarMonth(year: 2026, month: 12)]
        let text = try written(library(goal: nil, months: months))
        let first = try #require(text.range(of: "2026-12"))
        let second = try #require(text.range(of: "2027-01"))
        #expect(first.lowerBound < second.lowerBound)
    }

    /// The seconds are the ones `date -u` gives for the same text. Before 1582 the calendar stays Gregorian.
    @Test(arguments: [
        ("1970-01-01T00:00:00Z", 0),
        ("1969-12-31T23:59:59Z", -1),
        ("2000-02-29T12:00:00Z", 951_825_600),
        ("2026-03-12T12:04:00Z", 1_773_317_040),
        ("1582-10-10T00:00:00Z", -12_219_724_800),
        ("0000-01-01T00:00:00Z", -62_167_219_200),
        ("9999-12-31T23:59:59Z", 253_402_300_799),
    ])
    func aMomentIsReadAndWrittenAsItsText(text: String, seconds: Int) {
        let moment = Date(timeIntervalSince1970: TimeInterval(seconds))
        #expect(LibraryTimestamp.moment(text) == moment)
        #expect(LibraryTimestamp.text(moment) == text)
    }

    @Test(arguments: [
        "2026-03-12T12:04:00Z\n", "\n2026-03-12T12:04:00Z", "2026-03-12T24:00:00Z", "2026-03-12T12:60:00Z",
        "2026-03-12T12:04:60Z", "2026-02-29T12:04:00Z", "2026-03-12T12:04:00z", "2026-03-12 12:04:00Z",
        "2026-03-12T12:04Z", "２026-03-12T12:04:00Z",
    ])
    func aMomentInAnyOtherFormIsRefused(text: String) {
        #expect(LibraryTimestamp.moment(text) == nil)
    }

    @Test func nothingMayFollowAMonthDateOrTime() {
        #expect(LibraryTimestamp.month("2026-03") != nil)
        #expect(LibraryTimestamp.month("2026-03\n") == nil)
        #expect(LibraryTimestamp.date("2026-03-12") != nil)
        #expect(LibraryTimestamp.date("2026-03-12\n") == nil)
        #expect(LibraryTimestamp.time("20:00") != nil)
        #expect(LibraryTimestamp.time("20:00\n") == nil)
    }

    @Test func aMomentWithNoPlaceInTheFormatIsNotWritten() throws {
        for created in [Date(timeIntervalSince1970: 253_402_300_800), Date(timeIntervalSince1970: .infinity)] {
            let library = try library(goal: nil, notes: [note(created)])
            #expect(throws: LibraryWriteError.self) { try LibraryJson.write(library) }
        }
    }

    @Test func aCropThatIsNotFiniteIsNotWritten() throws {
        let library = try library(goal: nil, crop: Crop(x: .nan, y: 0.5, zoom: 1))
        #expect(throws: LibraryWriteError.self) { try LibraryJson.write(library) }
    }

    /// Android holds these numbers in 32 bits, so both refuse a larger one with the same check.
    @Test func aNumberBeyond32BitsIsAWrongValue() throws {
        let text = try written(library(goal: nil))
        for (from, to) in [
            (#""firstYear":2026"#, #""firstYear":3000000000"#), (#""width":20"#, #""width":3000000000"#),
        ] {
            #expect(text.contains(from))
            #expect(read(text.replacingOccurrences(of: from, with: to)) == .rejected(.fields))
        }
    }

    /// Also off the main actor: a conformance that only the main actor may use would be skipped there, and the text
    /// printed field by field.
    @Test func theDocumentsAndModelsPrintNothingOfTheUsers() async throws {
        var note = try note(.now)
        note.text = secret
        let goal = Goal(text: secret, category: .health, result: .partly)
        let library = try library(goal: goal, notes: [note])
        let values: [any Sendable] = [
            GoalDocument(text: secret, category: .health, result: .partly),
            NoteDocument(id: "n", date: "2026-03-01", text: secret, created: "2026-03-01T00:00:00Z"),
            goal, note, library, LibraryRead.loaded(library),
        ]
        let printed = await Task.detached {
            values.flatMap { value in
                var dumped = ""
                dump(value, to: &dumped)
                return ["\(value)", String(reflecting: value), dumped]
            }
        }.value
        for text in printed + values.map({ "\($0)" }) {
            #expect(!text.contains(secret))
        }
    }

    @Test func aRejectionHoldsNothingFromTheFile() throws {
        let broken = String(try written(library(goal: Goal(text: secret, category: nil, result: nil))).dropLast())
        let tooLong = try written(
            library(goal: Goal(text: String(repeating: secret, count: 10), category: nil, result: nil)))
        let wrongType = tooLong.replacingOccurrences(
            of: #""widgetHidden":false"#, with: #""widgetHidden":"\#(secret)""#)
        for document in [broken, tooLong, wrongType] {
            let result = read(document)
            guard case .rejected = result else {
                Issue.record("A broken document was loaded")
                continue
            }
            #expect(!String(reflecting: result).contains(secret))
        }
        #expect(read(tooLong) == .rejected(.goal))
    }
}
