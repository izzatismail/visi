package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.repository.Clock
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.time.Duration
import java.time.Instant
import java.time.LocalDate

class GetCurrentMonthUseCaseTest {
    @Test
    fun returnsTheMonthOfToday() {
        val useCase = GetCurrentMonthUseCase(clock { LocalDate.of(2026, 3, 31) })
        assertEquals(CalendarMonth(2026, 3), useCase())
    }

    @Test
    fun followsTheDateAcrossTheNewYear() {
        var today = LocalDate.of(2026, 12, 31)
        val useCase = GetCurrentMonthUseCase(clock { today })
        assertEquals(CalendarMonth(2026, 12), useCase())
        today = today.plusDays(1)
        assertEquals(CalendarMonth(2027, 1), useCase())
    }

    @Test
    fun rejectsAMonthOutsideTheYear() {
        assertThrows(IllegalArgumentException::class.java) { CalendarMonth(2026, 0) }
        assertThrows(IllegalArgumentException::class.java) { CalendarMonth(2026, 13) }
    }

    private fun clock(date: () -> LocalDate) =
        object : Clock {
            override fun now(): Instant = Instant.EPOCH

            override fun today(): LocalDate = date()

            override fun untilTomorrow(): Duration = Duration.ofDays(1)
        }
}
