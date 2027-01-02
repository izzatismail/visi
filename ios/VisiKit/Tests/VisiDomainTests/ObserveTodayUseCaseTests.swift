import Foundation
import Testing

@testable import VisiDomain

/// A clock at a time the test sets, in seconds from the start of 31 December 2026.
private struct MovingClock: VisiDomain.Clock {
    let seconds = MutableLiveValue(0)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    func now() -> Date { Date(timeIntervalSince1970: 1_798_675_200 + TimeInterval(seconds.value)) }

    func today() -> LocalDate {
        let parts = calendar.dateComponents([.year, .month, .day], from: now())
        return LocalDate(year: parts.year!, month: parts.month!, day: parts.day!)!
    }

    func untilTomorrow() -> Duration {
        .seconds(86_400 - (seconds.value % 86_400 + 86_400) % 86_400)
    }
}

/// `follow` with the test in place of time passing: each wait it asks for ends when the test says so.
private struct Following {
    var asked: AsyncStream<Duration>.Iterator
    let wake: AsyncStream<Void>.Continuation
    let today: ObserveTodayUseCase
    let task: Task<Void, Never>

    init(_ clock: MovingClock, before change: () -> Void = {}) {
        let (asked, ask) = AsyncStream.makeStream(of: Duration.self)
        let (woken, wake) = AsyncStream.makeStream(of: Void.self)
        let today = ObserveTodayUseCase(
            clock: clock,
            sleep: { wait in
                ask.yield(wait)
                for await _ in woken { break }
                try Task.checkCancellation()
            })
        change()
        self.asked = asked.makeAsyncIterator()
        self.wake = wake
        self.today = today
        task = Task { await today.follow() }
    }
}

@Suite(.timeLimit(.minutes(1)))
struct ObserveTodayUseCaseTests {
    private let clock = MovingClock()
    private let lastDay = LocalDate(year: 2026, month: 12, day: 31)

    @Test func theDateChangesAtMidnight() async {
        clock.seconds.value = 86_370  // 23:59:30
        var following = Following(clock)
        #expect(await following.asked.next() == .seconds(30))
        #expect(following.today().value == lastDay)
        clock.seconds.value += 30
        following.wake.yield()
        _ = await following.asked.next()
        #expect(following.today().value == LocalDate(year: 2027, month: 1, day: 1))
        following.task.cancel()
        await following.task.value
    }

    @Test func aReturnReadsTheClockAtOnce() async {
        // Set back while the app was away, as a change of clock or time zone does.
        var following = Following(clock) { clock.seconds.value = -86_400 }
        _ = await following.asked.next()
        #expect(following.today().value == LocalDate(year: 2026, month: 12, day: 30))
        following.task.cancel()
        await following.task.value
    }

    @Test func noWaitIsLongerThanAMinuteSoAChangedClockIsSeen() async {
        clock.seconds.value = 8 * 60 * 60
        var following = Following(clock)
        #expect(await following.asked.next() == .seconds(60))
        clock.seconds.value += 2 * 86_400
        following.wake.yield()
        _ = await following.asked.next()
        #expect(following.today().value == LocalDate(year: 2027, month: 1, day: 2))
        following.task.cancel()
        await following.task.value
    }
}

struct LiveValueTests {
    @Test func givesTheValueNowAndThenTheLatest() async {
        let value = MutableLiveValue(1)
        var values = value.values.makeAsyncIterator()
        #expect(await values.next(isolation: #isolation) == 1)
        value.value = 2
        value.value = 3
        #expect(await values.next(isolation: #isolation) == 3)
    }

    @Test func anUnchangedValueIsNotToldTwice() {
        let value = MutableLiveValue(1)
        let told = MutableLiveValue([Int]())
        let stop = value.watch {
            let new = value.value
            told.update { $0.append(new) }
        }
        value.setIfChanged(1)
        value.setIfChanged(2)
        value.setIfChanged(2)
        stop()
        value.setIfChanged(3)
        #expect(told.value == [1, 2])
    }

    @Test func aStreamThatIsDroppedStopsWatching() {
        let value = MutableLiveValue(1)
        do {
            let stream = value.values
            #expect(value.watcherCount == 1)
            _ = stream
        }
        #expect(value.watcherCount == 0)
    }
}
