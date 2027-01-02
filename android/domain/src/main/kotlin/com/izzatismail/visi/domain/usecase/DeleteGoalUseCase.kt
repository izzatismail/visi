package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.LibraryRepository

/** Removes the goal with its category and result, and keeps notes and photos (MON-9). The screen asks first. */
class DeleteGoalUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
) {
    suspend operator fun invoke(month: CalendarMonth): EditResult =
        repository.editMonth(month, emptyMonthLayouts) { MonthChange.To(it.copy(goal = null)) }
}
