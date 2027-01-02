package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import java.time.LocalDate

/** True from the first day of the month on (MON-6). */
internal fun CalendarMonth.hasStartedBy(today: LocalDate): Boolean =
    year < today.year || (year == today.year && month <= today.monthValue)
