/// The message a rejected library leads to (DATA-FORMAT.md, "Checks before any replacement").
public enum LibraryProblem: String, Sendable {
    case damaged, tooLarge, newerVersion, ruleBreaking
}

/// Which check a library failed. It is a fixed value that holds nothing of the user's, so it is safe in an error
/// message (PRI-3). The raw value is the name the shared fixtures use.
public enum LibraryCheck: String, Error, CaseIterable, Sendable {
    case fields, size, version, reminderTime, crop, months, goal, photos, picks, notes

    public var problem: LibraryProblem {
        switch self {
        case .fields, .reminderTime, .crop: .damaged
        case .size: .tooLarge
        case .version: .newerVersion
        case .months, .goal, .photos, .picks, .notes: .ruleBreaking
        }
    }
}

/// The document rules, run on a restore and before every save (ADR-003, rule 7). The checks on how the file is
/// written (size, the strict check, version, types, reminder time) belong to the reader; the rules on photo files run
/// on import only.
///
/// IDs are compared byte by byte: Swift calls some different strings equal, for example "K" and the Kelvin sign.
public enum LibraryChecks {
    public static let maxPhotos = 9
    public static let firstYears = 2000...2200
    private static let yearsAfterFirst = 200
    // The years 0000 to 9999, which is what `YYYY` can hold, in seconds from 1970.
    private static let createdRange = -62_167_219_200.0..<253_402_300_800.0

    /// The first check `library` fails, in the order below, or nil when it passes them all.
    public static func firstFailure(_ library: Library) -> LibraryCheck? {
        let months = library.months
        if !months.allSatisfy(hasValidValues) { return .fields }
        if !months.allSatisfy({ $0.photos.allSatisfy { isValid($0.crop) } }) { return .crop }
        if !hasValidMonths(library) { return .months }
        if !months.allSatisfy({ $0.goal.map(isValid) ?? true }) { return .goal }
        if !hasValidPhotos(months) { return .photos }
        if !months.allSatisfy(hasValidPicks) { return .picks }
        if !hasValidNotes(months) { return .notes }
        return nil
    }

    // A photo's file name becomes a path. Every byte is looked at, so nothing may follow, not even a line break.
    private static func hasValidValues(_ month: MonthEntry) -> Bool {
        month.photos.allSatisfy { isPhotoFile($0.file) }
            && month.photos.allSatisfy { isID($0.id) }
            && month.notes.allSatisfy { isID($0.id) }
            // The format holds these in 32 bits, as Android does.
            && month.photos.allSatisfy { Int32(exactly: $0.width) != nil && Int32(exactly: $0.height) != nil }
    }

    private static func isPhotoFile(_ file: String) -> Bool {
        file.utf8.count == 64 && file.utf8.allSatisfy { isDigit($0) || (UInt8(ascii: "a")...UInt8(ascii: "f")) ~= $0 }
    }

    private static func isID(_ id: String) -> Bool {
        (1...64).contains(id.utf8.count)
            && id.utf8.allSatisfy { byte in
                isDigit(byte) || (UInt8(ascii: "a")...UInt8(ascii: "z")) ~= byte
                    || (UInt8(ascii: "A")...UInt8(ascii: "Z")) ~= byte || byte == UInt8(ascii: "-")
            }
    }

    private static func isDigit(_ byte: UInt8) -> Bool {
        (UInt8(ascii: "0")...UInt8(ascii: "9")) ~= byte
    }

    // Written so that NaN fails.
    private static func isValid(_ crop: Crop) -> Bool {
        (0.0...1.0).contains(crop.x) && (0.0...1.0).contains(crop.y) && (1.0...8.0).contains(crop.zoom)
    }

    private static func hasValidMonths(_ library: Library) -> Bool {
        guard firstYears.contains(library.firstYear) else { return false }
        let years = library.firstYear...(library.firstYear + yearsAfterFirst)
        let months = library.months.map(\.month)
        return months.allSatisfy { years.contains($0.year) } && areUnique(months)
    }

    private static func isValid(_ goal: Goal) -> Bool {
        !TextRules.isBlank(goal.text)
            && TextRules.fits(goal.text, limit: TextRules.goalLimit)
            && !goal.text.unicodeScalars.contains { TextRules.isControl($0) || $0 == "\u{2028}" || $0 == "\u{2029}" }
    }

    private static func hasValidPhotos(_ months: [MonthEntry]) -> Bool {
        months.allSatisfy { month in
            month.photos.count <= maxPhotos && month.photos.allSatisfy { $0.width >= 1 && $0.height >= 1 }
        }
            && areUnique(months.flatMap { $0.photos.map { bytes($0.id) } })
    }

    private static func hasValidPicks(_ month: MonthEntry) -> Bool {
        let ids = Set(month.photos.map { bytes($0.id) })
        func isValid(_ picks: [String], for layout: Layout) -> Bool {
            let picked = picks.map(bytes)
            return picked.count <= layout.picks && areUnique(picked) && ids.isSuperset(of: picked)
        }
        return isValid(month.picks.single.map { [$0] } ?? [], for: .single)
            && isValid(month.picks.grid2, for: .grid2)
            && isValid(month.picks.grid3, for: .grid3)
    }

    private static func hasValidNotes(_ months: [MonthEntry]) -> Bool {
        months.allSatisfy { month in month.notes.allSatisfy { isValid($0, in: month) } }
            && areUnique(months.flatMap { $0.notes.map { bytes($0.id) } })
    }

    private static func isValid(_ note: Note, in month: MonthEntry) -> Bool {
        note.date.year == month.month.year
            && note.date.month == month.month.month
            && createdRange.contains(note.created.timeIntervalSince1970)
            && !TextRules.isBlank(note.text)
            && TextRules.fits(note.text, limit: TextRules.noteLimit)
            && !note.text.unicodeScalars.contains { TextRules.isControl($0) && !isNoteLineBreak($0) }
    }

    private static func isNoteLineBreak(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "\n", "\r", "\u{B}", "\u{C}", "\u{85}": true
        default: false
        }
    }

    private static func bytes(_ id: String) -> [UInt8] {
        Array(id.utf8)
    }

    private static func areUnique<Value: Hashable>(_ values: [Value]) -> Bool {
        Set(values).count == values.count
    }
}
