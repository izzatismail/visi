/// What became of a change the user asked for. It holds fixed values only, nothing of the user's (PRI-3).
public enum EditResult: Equatable, Sendable {
    /// Committed, or there was nothing to change.
    case saved
    /// Not done, and nothing was written.
    case refused(EditRefusal)
    /// The document could not be read or written: "save failed". The stored document is as it was.
    case failed
}

public enum EditRefusal: Equatable, Sendable {
    /// The text is empty or only spaces and line breaks (MON-13, NOTE-5).
    case blank
    /// The text is over its limit (MON-12, NOTE-5).
    case tooLong
    /// Notes and results open when the month starts (MON-6).
    case notStarted
    /// A result needs a goal (MON-7).
    case noGoal
    /// The note is not there any more.
    case notFound
    /// A note's date lies inside its month (NOTE-4).
    case dateOutsideMonth
    /// The changed library breaks another rule of the document, for example a month before the first year.
    case breaksRule
}
