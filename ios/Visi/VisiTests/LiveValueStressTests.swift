import Foundation
import Testing
import VisiDomain

@testable import Visi

/// A repository that is only its state, which the test sets as fast as it can.
private nonisolated struct StateOnlyRepository: LibraryRepository {
    let published = MutableLiveValue<LibraryState?>(nil)

    var state: any LiveValue<LibraryState?> { published }

    func load() async throws -> LibraryState { .readFailed }

    func edit(_ change: @Sendable (Library) throws -> Library) async throws -> SaveResult { .failed }
}

/// A writer that sets a value while observers of it are cancelled over and over. The writer is the library's only
/// one, so it may never be held up by an observer that is going away.
@Suite(.serialized, .timeLimit(.minutes(1)))
nonisolated struct LiveValueStressTests {
    private func writesWhileCancelling(
        set: @escaping @Sendable (Int) -> Void,
        observe: @escaping @Sendable () async -> Void
    ) async {
        let writes = Box(0)
        let done = Box(false)
        // A thread of its own, as the store has a queue of its own.
        Thread.detachNewThread {
            var number = 0
            while !done.value {
                number += 1
                set(number)
                writes.value = number
            }
        }
        let observers = (0..<8).map { _ in
            Task.detached {
                while !done.value {
                    let task = Task.detached { await observe() }
                    await Task.yield()
                    task.cancel()
                    await task.value
                }
            }
        }
        var last = 0
        var still = 0
        for _ in 0..<12 where still < 3 {
            try? await Task.sleep(for: .seconds(1))
            still = writes.value == last ? still + 1 : 0
            last = writes.value
        }
        done.value = true
        #expect(still < 3, "The writer stopped after \(last) writes")
        // A stuck observer never ends, so they are waited for only when nothing is stuck.
        if still < 3 {
            for observer in observers { await observer.value }
        }
    }

    @Test func aWriterIsNotHeldUpByCancelledValueStreams() async {
        let value = MutableLiveValue(0)
        await writesWhileCancelling(
            set: { value.value = $0 },
            observe: { for await _ in value.values {} }
        )
    }

    @Test func aWriterIsNotHeldUpByCancelledMonthObservers() async {
        let repository = StateOnlyRepository()
        let clock = FixedClock()
        let observeMonth = ObserveMonthUseCase(
            repository: repository,
            observeToday: ObserveTodayUseCase(clock: clock),
            emptyMonthLayouts: EmptyMonthLayouts()
        )
        await writesWhileCancelling(
            set: { repository.published.value = $0.isMultiple(of: 2) ? .readFailed : nil },
            observe: { for await _ in observeMonth(CalendarMonth(year: 2026, month: 3)) {} }
        )
    }
}
