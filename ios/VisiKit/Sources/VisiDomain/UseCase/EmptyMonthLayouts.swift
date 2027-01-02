/// The layouts chosen for months that have nothing in them. Such a month is not stored, so its layout lasts only as
/// long as the app runs, and is stored with the month's first goal, photo or note (PHO-7). One for the whole app.
/// What is held for a month that is stored is not used, and is replaced when the month next empties.
public final class EmptyMonthLayouts: Sendable {
    let layouts = MutableLiveValue<[CalendarMonth: Layout]>([:])

    public init() {}

    func remember(_ month: CalendarMonth, _ layout: Layout) {
        layouts.update { $0[month] = layout == .single ? nil : layout }
    }
}

/// A month the document does not hold.
func emptyMonth(_ month: CalendarMonth, layouts: [CalendarMonth: Layout]) -> MonthEntry {
    MonthEntry(
        month: month,
        goal: nil,
        layout: layouts[month] ?? .single,
        photos: [],
        picks: Picks(single: nil, grid2: [], grid3: []),
        notes: []
    )
}
