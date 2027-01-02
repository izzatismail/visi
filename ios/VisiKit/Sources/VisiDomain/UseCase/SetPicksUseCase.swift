/// Sets which of the month's photos a layout shows, in the order given (PHO-4). More than the layout holds, a photo
/// twice or one the month does not have is refused by the document checks.
public struct SetPicksUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
    }

    public func callAsFunction(_ month: CalendarMonth, layout: Layout, photoIDs: [String]) async -> EditResult {
        // The single view holds one ID, not a list, so a second one cannot reach the checks.
        if photoIDs.count > layout.picks { return .refused(.breaksRule) }
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            // Checked here too: a month with nothing in it is left out before the document checks could see it.
            let own = Set(entry.photos.map { Array($0.id.utf8) })
            guard photoIDs.allSatisfy({ own.contains(Array($0.utf8)) }) else { return .refuse(.breaksRule) }
            var entry = entry
            switch layout {
            case .single: entry.picks.single = photoIDs.first
            case .grid2: entry.picks.grid2 = photoIDs
            case .grid3: entry.picks.grid3 = photoIDs
            }
            return .to(entry)
        }
    }
}
