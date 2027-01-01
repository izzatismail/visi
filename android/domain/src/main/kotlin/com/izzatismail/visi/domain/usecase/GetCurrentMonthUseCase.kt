package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.Clock

/** The month the phone is in now. */
class GetCurrentMonthUseCase(
    private val clock: Clock,
) {
    operator fun invoke(): CalendarMonth = clock.today().let { CalendarMonth(it.year, it.monthValue) }
}
