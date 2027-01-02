package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Category
import com.izzatismail.visi.domain.model.Goal
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.rules.TextRules

/**
 * Sets or edits the month's goal and category, together (MON-14). A result already set stays. Any month may have a
 * goal, also one not started (MON-6).
 */
class SaveGoalUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        text: String,
        category: Category?,
    ): EditResult {
        val stored = TextRules.storedLine(text)
        if (TextRules.isBlank(stored)) return EditResult.Refused(EditRefusal.BLANK)
        if (!TextRules.fits(stored, TextRules.GOAL_LIMIT)) return EditResult.Refused(EditRefusal.TOO_LONG)
        return repository.editMonth(month, emptyMonthLayouts) {
            MonthChange.To(it.copy(goal = Goal(stored, category, it.goal?.result)))
        }
    }
}
