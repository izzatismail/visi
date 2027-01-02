/// One month as it is to be shown.
public enum MonthState: Equatable, Sendable {
    /// The library has not been read yet.
    case loading
    /// "Couldn't load this month" (ADR-003, rule 5). `LoadLibraryUseCase` tries again.
    case couldNotLoad
    /// `entry` is empty when nothing is stored for the month, and its notes are newest first. `hasStarted` is false
    /// for a month that has not started: notes and result are then unavailable (MON-6).
    case loaded(entry: MonthEntry, hasStarted: Bool, firstYear: Int)
}

/// The month, kept up to date with what is saved and with the date.
public struct ObserveMonthUseCase: Sendable {
    private let repository: any LibraryRepository
    private let observeToday: ObserveTodayUseCase
    private let emptyMonthLayouts: EmptyMonthLayouts

    public init(
        repository: any LibraryRepository,
        observeToday: ObserveTodayUseCase,
        emptyMonthLayouts: EmptyMonthLayouts
    ) {
        self.repository = repository
        self.observeToday = observeToday
        self.emptyMonthLayouts = emptyMonthLayouts
    }

    /// The state now, then each that differs from the one before.
    public func callAsFunction(_ month: CalendarMonth) -> AsyncStream<MonthState> {
        let (changes, changed) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let stops = [
            repository.state.watch { _ in changed.yield() },
            observeToday().watch { _ in changed.yield() },
            emptyMonthLayouts.layouts.watch { _ in changed.yield() },
        ]
        let (states, continuation) = AsyncStream.makeStream(
            of: MonthState.self, bufferingPolicy: .bufferingNewest(1))
        let task = Task {
            var shown: MonthState?
            for await _ in changes {
                let next = state(of: month)
                if next != shown { continuation.yield(next) }
                shown = next
            }
        }
        continuation.onTermination = { _ in
            task.cancel()
            for stop in stops { stop() }
        }
        return states
    }

    private func state(of month: CalendarMonth) -> MonthState {
        switch repository.state.value {
        case nil:
            return .loading
        case .loaded(let library):
            var entry =
                library.months.first { $0.month == month }
                ?? emptyMonth(month, layouts: emptyMonthLayouts.layouts.value)
            entry.notes = newestFirst(entry.notes)
            return .loaded(
                entry: entry,
                hasStarted: month.hasStarted(by: observeToday().value),
                firstYear: library.firstYear
            )
        case .missing, .rejected, .readFailed:
            return .couldNotLoad
        }
    }

    // By date, then by the time written, newest first; of two alike, the one added later.
    private func newestFirst(_ notes: [Note]) -> [Note] {
        notes.enumerated().sorted { one, other in
            let (a, b) = (one.element, other.element)
            if a.date != b.date {
                return (a.date.year, a.date.month, a.date.day) > (b.date.year, b.date.month, b.date.day)
            }
            if a.created != b.created { return a.created > b.created }
            return one.offset > other.offset
        }
        .map(\.element)
    }
}
