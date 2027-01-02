// library.json exactly as DATA-FORMAT.md writes it. An optional property may be absent; all others are required.
// `null` is refused everywhere, so an optional one is read with `decodeIfThere`, not `decodeIfPresent`.
//
// `Codable` skips unknown keys, keeps one of two repeated keys, and takes 1.0 for 1 and a trailing comma.
// `StrictJson` refuses such files before these types see them; `JsonShape.library` below tells it the keys.

nonisolated struct LibraryDocument: Codable {
    let format: String
    let version: Int
    let firstYear: Int
    let settings: SettingsDocument
    let months: [MonthDocument]
}

nonisolated struct SettingsDocument: Codable {
    let reminders: RemindersDocument
    let widgetHidden: Bool
}

nonisolated struct RemindersDocument: Codable {
    let midMonth: Bool
    let monthEnd: Bool
    let firstNudge: Bool
    let time: String
}

nonisolated struct MonthDocument: Codable {
    let month: String
    let goal: GoalDocument?
    let layout: LayoutName
    let photos: [PhotoDocument]
    let picks: PicksDocument
    let notes: [NoteDocument]
}

nonisolated extension MonthDocument {
    // In an extension, so the memberwise initialiser stays.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        month = try values.decode(String.self, forKey: .month)
        goal = try values.decodeIfThere(GoalDocument.self, forKey: .goal)
        layout = try values.decode(LayoutName.self, forKey: .layout)
        photos = try values.decode([PhotoDocument].self, forKey: .photos)
        picks = try values.decode(PicksDocument.self, forKey: .picks)
        notes = try values.decode([NoteDocument].self, forKey: .notes)
    }
}

nonisolated struct GoalDocument: Codable {
    let text: String
    let category: CategoryName?
    let result: ResultName?
}

nonisolated extension GoalDocument {
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        text = try values.decode(String.self, forKey: .text)
        category = try values.decodeIfThere(CategoryName.self, forKey: .category)
        result = try values.decodeIfThere(ResultName.self, forKey: .result)
    }
}

// Prints nothing of the user's (PRI-3).
nonisolated extension GoalDocument: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    var description: String { "GoalDocument" }
    var debugDescription: String { description }
    var customMirror: Mirror { Mirror(self, children: [:]) }
}

nonisolated enum CategoryName: String, Codable {
    case health, career, money, family, learning, travel, personal, other
}

nonisolated enum ResultName: String, Codable {
    case achieved, partly, notYet
}

nonisolated enum LayoutName: String, Codable {
    case single, grid2, grid3
}

nonisolated struct PhotoDocument: Codable {
    let id: String
    let file: String
    let width: Int
    let height: Int
    let crop: CropDocument
}

nonisolated struct CropDocument: Codable {
    let x: Double
    let y: Double
    let zoom: Double
}

nonisolated struct PicksDocument: Codable {
    /// Absent when nothing is picked for the single view.
    let single: String?
    let grid2: [String]
    let grid3: [String]
}

nonisolated extension PicksDocument {
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        single = try values.decodeIfThere(String.self, forKey: .single)
        grid2 = try values.decode([String].self, forKey: .grid2)
        grid3 = try values.decode([String].self, forKey: .grid3)
    }
}

nonisolated struct NoteDocument: Codable {
    let id: String
    let date: String
    let text: String
    let created: String
}

nonisolated extension NoteDocument: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    var description: String { "NoteDocument" }
    var debugDescription: String { description }
    var customMirror: Mirror { Mirror(self, children: [:]) }
}

nonisolated extension KeyedDecodingContainer {
    /// Nil when the key is absent. A `null` is not absent: it is decoded, and refused.
    func decodeIfThere<Value: Decodable>(_ type: Value.Type, forKey key: Key) throws -> Value? {
        contains(key) ? try decode(type, forKey: key) : nil
    }
}

nonisolated extension JsonShape {
    /// The keys of the types above, and which numbers are whole ones.
    static let library: JsonShape = {
        func keys(_ shapes: [String: JsonShape]) -> JsonShape {
            .object(Dictionary(uniqueKeysWithValues: shapes.map { (Array($0.key.utf8), $0.value) }))
        }
        let reminders = keys(["midMonth": .any, "monthEnd": .any, "firstNudge": .any, "time": .any])
        let crop = keys(["x": .decimal, "y": .decimal, "zoom": .decimal])
        let photo = keys(["id": .any, "file": .any, "width": .wholeNumber, "height": .wholeNumber, "crop": crop])
        let month = keys([
            "month": .any,
            "goal": keys(["text": .any, "category": .any, "result": .any]),
            "layout": .any,
            "photos": .list(photo),
            "picks": keys(["single": .any, "grid2": .any, "grid3": .any]),
            "notes": .list(keys(["id": .any, "date": .any, "text": .any, "created": .any])),
        ])
        return keys([
            "format": .any,
            "version": .wholeNumber,
            "firstYear": .wholeNumber,
            "settings": keys(["reminders": reminders, "widgetHidden": .any]),
            "months": .list(month),
        ])
    }()
}
