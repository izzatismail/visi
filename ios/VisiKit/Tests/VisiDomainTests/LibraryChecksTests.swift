import Foundation
import Testing
import VisiDomain

// The rules both apps share are tested with shared/fixtures/library; these are the cases JSON cannot hold, and the
// ones where Swift itself differs from Android.
struct LibraryChecksTests {
    private let empty = MonthEntry(
        month: CalendarMonth(year: 2026, month: 3),
        goal: nil,
        layout: .single,
        photos: [],
        picks: Picks(single: nil, grid2: [], grid3: []),
        notes: []
    )

    private let photo = Photo(
        id: "p", file: String(repeating: "a", count: 64), width: 10, height: 10, crop: Crop(x: 0.5, y: 0.5, zoom: 1))

    private func check(_ month: MonthEntry) -> LibraryCheck? {
        let time = LocalTime(hour: 20, minute: 0)!
        let settings = Settings(
            reminders: ReminderSettings(midMonth: true, monthEnd: true, firstNudge: true, time: time),
            widgetHidden: false
        )
        return LibraryChecks.firstFailure(Library(firstYear: 2026, settings: settings, months: [month]))
    }

    private func month(photo: Photo, picks: [String] = []) -> MonthEntry {
        var month = empty
        month.photos = [photo]
        month.picks.grid2 = picks
        return month
    }

    private func note(id: String = "n", text: String = "x") -> Note {
        Note(
            id: id, date: LocalDate(year: 2026, month: 3, day: 1)!, text: text, created: Date(timeIntervalSince1970: 0))
    }

    @Test func aCropThatIsNotAFiniteNumberIsRefused() {
        for value in [Double.nan, .infinity, -.infinity] {
            for crop in [
                Crop(x: value, y: 0.5, zoom: 1), Crop(x: 0.5, y: value, zoom: 1), Crop(x: 0.5, y: 0.5, zoom: value),
            ] {
                var bad = photo
                bad.crop = crop
                #expect(check(month(photo: bad)) == .crop)
            }
        }
    }

    @Test func aSaveIsRefusedForWhatAReaderWouldRefuse() {
        #expect(check(month(photo: photo)) == nil)
        var path = photo
        path.file = "../library"
        #expect(check(month(photo: path)) == .fields)
    }

    @Test(arguments: ["\n", "\r", "\r\n", "\u{301}", " "])
    func nothingMayFollowAnIDOrAFileName(suffix: String) {
        var longID = photo
        longID.id = "p" + suffix
        var longFile = photo
        longFile.file += suffix
        var noted = empty
        noted.notes = [note(id: "n" + suffix)]
        for month in [month(photo: longID), month(photo: longFile), noted] {
            #expect(check(month) == .fields)
        }
    }

    @Test func aPickMustBeTheIDItselfNotOneSwiftCallsEqual() {
        var lettered = photo
        lettered.id = "K"
        #expect(check(month(photo: lettered, picks: ["K"])) == nil)
        // The Kelvin sign, which Swift's `==` takes for "K".
        #expect("\u{212A}" == "K")
        #expect(check(month(photo: lettered, picks: ["\u{212A}"])) == .picks)
    }

    @Test func aMonthWithNoGoalPhotoOrNoteIsEmpty() {
        #expect(empty.isEmpty)
        var layout = empty
        layout.layout = .grid3
        #expect(layout.isEmpty)
        var goal = empty
        goal.goal = Goal(text: "Run", category: nil, result: nil)
        #expect(!goal.isEmpty)
        #expect(!month(photo: photo).isEmpty)
        var noted = empty
        noted.notes = [note()]
        #expect(!noted.isEmpty)
    }

    @Test func aModelPrintsNoneOfTheUsersWords() {
        var month = empty
        month.goal = Goal(text: "Private goal", category: .health, result: nil)
        month.notes = [note(text: "Private note")]
        var dumped = ""
        dump(month, to: &dumped)
        for printed in ["\(month)", String(reflecting: month), dumped] {
            #expect(!printed.contains("Private"))
        }
        #expect("\(Goal(text: "Private goal", category: .health, result: .partly))" == "Goal")
    }
}
