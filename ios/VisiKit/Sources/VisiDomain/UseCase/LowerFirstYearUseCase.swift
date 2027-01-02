/// For a phone whose clock was ahead at the first start: when the app opens or returns and the phone's year is before
/// the first year, the first year is lowered to it. It is never raised. It does nothing when the phone's year is before
/// the years a library may start in, as on a phone that has lost its clock, or when the library cannot be loaded.
public struct LowerFirstYearUseCase: Sendable {
    private let repository: any LibraryRepository
    private let clock: any Clock

    public init(repository: any LibraryRepository, clock: any Clock) {
        self.repository = repository
        self.clock = clock
    }

    public func callAsFunction() async {
        let year = clock.today().year
        if year < LibraryChecks.firstYears.lowerBound { return }
        var state = repository.state.value
        if state == nil { state = try? await repository.load() }
        guard case .loaded(let library) = state, year < library.firstYear else { return }
        _ = try? await repository.edit { library in
            var library = library
            // Lowering the first year also lowers the last year a month may have: no saved month may pass it.
            let lowest = library.months.map { $0.month.year - LibraryChecks.yearsAfterFirst }.max() ?? year
            library.firstYear = min(max(year, lowest), library.firstYear)
            return library
        }
    }
}
