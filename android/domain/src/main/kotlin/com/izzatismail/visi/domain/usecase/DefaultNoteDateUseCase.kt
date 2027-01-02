package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.Clock
import java.time.LocalDate

/** Today, for a note of the current month. Null for another month: the user then picks the date (NOTE-4). */
class DefaultNoteDateUseCase(
    private val clock: Clock,
) {
    operator fun invoke(month: CalendarMonth): LocalDate? =
        clock.today().takeIf { it.year == month.year && it.monthValue == month.month }
}
