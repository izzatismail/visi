package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.model.MonthEntry
import com.izzatismail.visi.domain.model.Picks
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

/**
 * The layouts chosen for months that have nothing in them. Such a month is not stored, so its layout lasts only as
 * long as the app runs, and is stored with the month's first goal, photo or note (PHO-7). One for the whole app.
 * What is held for a month that is stored is not used, and is replaced when the month next empties.
 */
class EmptyMonthLayouts {
    private val chosen = MutableStateFlow(emptyMap<CalendarMonth, Layout>())

    internal val layouts: StateFlow<Map<CalendarMonth, Layout>> = chosen.asStateFlow()

    internal fun remember(
        month: CalendarMonth,
        layout: Layout,
    ) = chosen.update { if (layout == Layout.SINGLE) it - month else it + (month to layout) }
}

/** A month the document does not hold. */
internal fun emptyMonth(
    month: CalendarMonth,
    layouts: Map<CalendarMonth, Layout>,
) = MonthEntry(
    month = month,
    goal = null,
    layout = layouts[month] ?: Layout.SINGLE,
    photos = emptyList(),
    picks = Picks(null, emptyList(), emptyList()),
    notes = emptyList(),
)
