enum MonthChange {
    case to(MonthEntry)
    case refuse(EditRefusal)
}

extension LibraryRepository {
    /// Changes one month. `change` gets the latest stored month, inside the single writer (ADR-003, P2), or an empty
    /// one. A month left with nothing in it is taken out of the document (REC-15).
    func editMonth(
        _ month: CalendarMonth,
        _ emptyMonthLayouts: EmptyMonthLayouts,
        _ change: @Sendable (MonthEntry) -> MonthChange
    ) async -> EditResult {
        // Carried back from inside the writer.
        let refusal = MutableLiveValue<EditRefusal?>(nil)
        let result = try? await edit { library in
            var library = library
            let index = library.months.firstIndex { $0.month == month }
            let current =
                index.map { library.months[$0] } ?? emptyMonth(month, layouts: emptyMonthLayouts.layouts.value)
            switch change(current) {
            case .refuse(let reason):
                refusal.value = reason
            case .to(let entry):
                // Before the commit, so that a month that empties does not show the default layout meanwhile.
                // It is never forgotten after the commit: a later change, which may already have emptied the
                // month, would lose what it remembered. While the month is stored, what is remembered is not used.
                if entry.isEmpty { emptyMonthLayouts.remember(month, entry.layout) }
                if let index { library.months.remove(at: index) }
                if !entry.isEmpty {
                    let later = library.months.firstIndex {
                        ($0.month.year, $0.month.month) > (month.year, month.month)
                    }
                    library.months.insert(entry, at: later ?? library.months.endIndex)
                }
            }
            return library
        }
        if let reason = refusal.value { return .refused(reason) }
        switch result {
        case .saved:
            return .saved
        case .refused:
            return .refused(.breaksRule)
        // No result means the library was entered from inside a session, and nothing was written.
        case .failed, nil:
            return .failed
        }
    }
}
