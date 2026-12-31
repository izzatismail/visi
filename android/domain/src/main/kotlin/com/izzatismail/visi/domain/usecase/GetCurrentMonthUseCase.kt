package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import java.time.LocalDate

/** The month the phone is in now. [today] is passed in so tests can fix the date. */
class GetCurrentMonthUseCase(
    private val today: () -> LocalDate,
) {
    operator fun invoke(): CalendarMonth = today().let { CalendarMonth(it.year, it.monthValue) }
}
