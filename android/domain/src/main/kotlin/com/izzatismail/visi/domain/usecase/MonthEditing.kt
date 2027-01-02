package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.repository.SaveResult

internal sealed interface MonthChange {
    data class To(
        val entry: MonthEntry,
    ) : MonthChange

    data class Refuse(
        val reason: EditRefusal,
    ) : MonthChange
}

/**
 * Changes one month. [change] gets the latest stored month, inside the single writer (ADR-003, P2), or an empty
 * one. A month left with nothing in it is taken out of the document (REC-15).
 */
internal suspend fun LibraryRepository.editMonth(
    month: CalendarMonth,
    emptyMonthLayouts: EmptyMonthLayouts,
    change: (MonthEntry) -> MonthChange,
): EditResult {
    var refusal: EditRefusal? = null
    var keptSomething = false
    val result =
        edit { library ->
            val index = library.months.indexOfFirst { it.month == month }
            val current =
                if (index < 0) emptyMonth(month, emptyMonthLayouts.layouts.value) else library.months[index]
            when (val changed = change(current)) {
                is MonthChange.Refuse -> {
                    refusal = changed.reason
                    library
                }

                is MonthChange.To -> {
                    val entry = changed.entry
                    keptSomething = !entry.isEmpty
                    // Before the commit, so that a month that empties does not show the default layout meanwhile.
                    if (entry.isEmpty) emptyMonthLayouts.remember(month, entry.layout)
                    val others = library.months.filter { it.month != month }
                    val months =
                        if (entry.isEmpty) {
                            others
                        } else {
                            (others + entry).sortedWith(compareBy({ it.month.year }, { it.month.month }))
                        }
                    library.copy(months = months)
                }
            }
        }
    refusal?.let { return EditResult.Refused(it) }
    return when (result) {
        is SaveResult.Saved -> {
            if (keptSomething) emptyMonthLayouts.forget(month)
            EditResult.Saved
        }

        is SaveResult.Refused -> {
            EditResult.Refused(EditRefusal.BREAKS_RULE)
        }

        SaveResult.Failed -> {
            EditResult.Failed
        }
    }
}
