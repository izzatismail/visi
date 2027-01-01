import Foundation

// The user's data, as DATA-FORMAT.md describes it. Both apps use these names.
// A model can hold values that break a rule; LibraryChecks says whether it may be stored or restored.
// Goals and notes leave the user's words out of every description, so they cannot reach a log or a crash (PRI-3).

public struct Library: Equatable, Sendable {
    /// The first year the user can open.
    public var firstYear: Int
    public var settings: Settings
    /// At most one entry per month, oldest first.
    public var months: [MonthEntry]

    public init(firstYear: Int, settings: Settings, months: [MonthEntry]) {
        self.firstYear = firstYear
        self.settings = settings
        self.months = months
    }
}

public struct Settings: Equatable, Sendable {
    public var reminders: ReminderSettings
    public var widgetHidden: Bool

    public init(reminders: ReminderSettings, widgetHidden: Bool) {
        self.reminders = reminders
        self.widgetHidden = widgetHidden
    }
}

public struct ReminderSettings: Equatable, Sendable {
    public var midMonth: Bool
    public var monthEnd: Bool
    public var firstNudge: Bool
    public var time: LocalTime

    public init(midMonth: Bool, monthEnd: Bool, firstNudge: Bool, time: LocalTime) {
        self.midMonth = midMonth
        self.monthEnd = monthEnd
        self.firstNudge = firstNudge
        self.time = time
    }
}

public struct MonthEntry: Equatable, Sendable {
    public var month: CalendarMonth
    public var goal: Goal?
    public var layout: Layout
    /// In the user's order.
    public var photos: [Photo]
    public var picks: Picks
    public var notes: [Note]

    public init(month: CalendarMonth, goal: Goal?, layout: Layout, photos: [Photo], picks: Picks, notes: [Note]) {
        self.month = month
        self.goal = goal
        self.layout = layout
        self.photos = photos
        self.picks = picks
        self.notes = notes
    }

    /// No goal, photo, note or result (REC-15). A result lives inside the goal. Empty months are not stored.
    public var isEmpty: Bool { goal == nil && photos.isEmpty && notes.isEmpty }
}

/// Category and result live inside the goal, so neither can exist without one (MON-14, D50).
public struct Goal: Equatable, Sendable {
    public var text: String
    public var category: Category?
    public var result: GoalResult?

    public init(text: String, category: Category?, result: GoalResult?) {
        self.text = text
        self.category = category
        self.result = result
    }
}

extension Goal: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "Goal" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: [:]) }
}

public enum Category: CaseIterable, Sendable {
    case health, career, money, family, learning, travel, personal, other
}

public enum GoalResult: CaseIterable, Sendable {
    case achieved, partly, notYet
}

/// How a month is shown.
public enum Layout: CaseIterable, Sendable {
    case single, grid2, grid3

    /// How many photos the user can pick for it.
    public var picks: Int {
        switch self {
        case .single: 1
        case .grid2: 4
        case .grid3: 8
        }
    }
}

public struct Photo: Equatable, Sendable {
    public var id: String
    /// SHA-256 of the JPEG, 64 hex digits; the file is `photos/<file>.jpg`.
    public var file: String
    public var width: Int
    public var height: Int
    public var crop: Crop

    public init(id: String, file: String, width: Int, height: Int, crop: Crop) {
        self.id = id
        self.file = file
        self.width = width
        self.height = height
        self.crop = crop
    }
}

/// Centre point from 0 to 1 and zoom from 1 to 8.
public struct Crop: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var zoom: Double

    public init(x: Double, y: Double, zoom: Double) {
        self.x = x
        self.y = y
        self.zoom = zoom
    }
}

/// The IDs of the photos each layout shows.
public struct Picks: Equatable, Sendable {
    public var single: String?
    public var grid2: [String]
    public var grid3: [String]

    public init(single: String?, grid2: [String], grid3: [String]) {
        self.single = single
        self.grid2 = grid2
        self.grid3 = grid3
    }
}

public struct Note: Equatable, Sendable {
    public var id: String
    public var date: LocalDate
    public var text: String
    public var created: Date

    public init(id: String, date: LocalDate, text: String, created: Date) {
        self.id = id
        self.date = date
        self.text = text
        self.created = created
    }
}

extension Note: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "Note(date: \(date.year)-\(date.month)-\(date.day))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: [:]) }
}
