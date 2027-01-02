import Foundation

/// The phone's time, behind a protocol so tests can fix it.
public protocol Clock: Sendable {
    /// The moment now, for example when a note is created.
    func now() -> Date

    /// The date now where the phone is.
    func today() -> LocalDate

    /// How long until `today` changes where the phone is.
    func untilTomorrow() -> Duration
}
