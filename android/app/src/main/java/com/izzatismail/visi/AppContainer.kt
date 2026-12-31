package com.izzatismail.visi

import com.izzatismail.visi.domain.usecase.GetCurrentMonthUseCase
import java.time.LocalDate

/** Wiring by hand (ADR-002): one container, created at start. */
class AppContainer {
    val getCurrentMonth = GetCurrentMonthUseCase { LocalDate.now() }
}
