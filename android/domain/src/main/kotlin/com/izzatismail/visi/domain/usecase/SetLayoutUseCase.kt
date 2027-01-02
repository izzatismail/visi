package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.repository.LibraryRepository

/** Chooses how a month is shown (PHO-7). On a month with nothing in it, see [EmptyMonthLayouts]. */
class SetLayoutUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        layout: Layout,
    ): EditResult = repository.editMonth(month, emptyMonthLayouts) { MonthChange.To(it.copy(layout = layout)) }
}
