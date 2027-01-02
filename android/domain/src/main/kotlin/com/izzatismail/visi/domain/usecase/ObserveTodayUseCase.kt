package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.repository.Clock
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.LocalDate

/**
 * The date where the phone is, for the whole app (MON-10). It changes at midnight while [follow] runs, and [follow]
 * reads the clock at once, so a return to the app takes a new date, time zone or clock setting.
 */
class ObserveTodayUseCase(
    private val clock: Clock,
) {
    private val today = MutableStateFlow(clock.today())

    operator fun invoke(): StateFlow<LocalDate> = today.asStateFlow()

    /** Runs while the app is on screen, until cancelled. */
    suspend fun follow(): Nothing {
        while (true) {
            today.value = clock.today()
            // Never long in one wait, for a clock or zone that changes with the app on screen.
            delay(clock.untilTomorrow().toMillis().coerceIn(1, LONGEST_WAIT_MS))
        }
    }

    private companion object {
        const val LONGEST_WAIT_MS = 60_000L
    }
}
