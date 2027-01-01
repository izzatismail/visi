import VisiDomain

/// Wiring by hand (ADR-002): one container, created at start.
final class AppContainer {
    let getCurrentMonth = GetCurrentMonthUseCase(clock: DeviceClock())
}
