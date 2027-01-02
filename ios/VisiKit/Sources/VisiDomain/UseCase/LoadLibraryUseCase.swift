/// Reads the document again: the Retry of "Couldn't load this month". The result shows in `ObserveMonthUseCase`.
public struct LoadLibraryUseCase: Sendable {
    private let repository: any LibraryRepository

    public init(repository: any LibraryRepository) {
        self.repository = repository
    }

    public func callAsFunction() async {
        // It throws only when called from inside a session, which no screen does.
        _ = try? await repository.load()
    }
}
