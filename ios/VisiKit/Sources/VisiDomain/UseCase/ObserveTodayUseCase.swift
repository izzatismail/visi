/// The date where the phone is, for the whole app (MON-10). It changes at midnight while `follow` runs, and `follow`
/// reads the clock at once, so a return to the app takes a new date, time zone or clock setting.
public final class ObserveTodayUseCase: Sendable {
    private static let longestWait = Duration.seconds(60)

    private let clock: any Clock
    private let sleep: @Sendable (Duration) async throws -> Void
    private let today: MutableLiveValue<LocalDate>

    /// `sleep` is for tests, which take the place of time passing.
    public init(
        clock: any Clock,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.clock = clock
        self.sleep = sleep
        today = MutableLiveValue(clock.today())
    }

    public func callAsFunction() -> any LiveValue<LocalDate> {
        today
    }

    /// Runs while the app is on screen, until cancelled.
    public func follow() async {
        while !Task.isCancelled {
            // Only a new date is a change, as with Android's StateFlow.
            today.setIfChanged(clock.today())
            // Never long in one wait, for a clock or zone that changes with the app on screen.
            let wait = min(max(clock.untilTomorrow(), .milliseconds(1)), Self.longestWait)
            do { try await sleep(wait) } catch { return }
        }
    }
}
