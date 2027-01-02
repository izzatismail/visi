package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.GoalResult
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository

/** Sets the result, or clears it with null, once the month has started (MON-6) and only beside a goal (MON-7). */
class SetResultUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
    private val clock: Clock,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        result: GoalResult?,
    ): EditResult {
        if (!month.hasStartedBy(clock.today())) return EditResult.Refused(EditRefusal.NOT_STARTED)
        return repository.editMonth(month, emptyMonthLayouts) {
            val goal = it.goal
            when {
                goal != null -> MonthChange.To(it.copy(goal = goal.copy(result = result)))
                result == null -> MonthChange.To(it)
                else -> MonthChange.Refuse(EditRefusal.NO_GOAL)
            }
        }
    }
}
