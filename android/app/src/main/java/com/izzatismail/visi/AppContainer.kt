package com.izzatismail.visi

import com.izzatismail.visi.data.DeviceClock
import com.izzatismail.visi.domain.usecase.GetCurrentMonthUseCase

/** Wiring by hand (ADR-002): one container, created at start. */
class AppContainer {
    val getCurrentMonth = GetCurrentMonthUseCase(DeviceClock)
}
