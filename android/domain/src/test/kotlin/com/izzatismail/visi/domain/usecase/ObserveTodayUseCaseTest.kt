package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.repository.Clock
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneOffset

@OptIn(ExperimentalCoroutinesApi::class)
class ObserveTodayUseCaseTest {
    private var time = LocalDateTime.of(2026, 12, 31, 23, 59, 30)

    private val clock =
        object : Clock {
            override fun now(): Instant = time.toInstant(ZoneOffset.UTC)

            override fun today(): LocalDate = time.toLocalDate()

            override fun untilTomorrow(): Duration = Duration.between(time, today().plusDays(1).atStartOfDay())
        }

    @Test
    fun theDateChangesAtMidnight() =
        runTest {
            val observeToday = ObserveTodayUseCase(clock)
            val following = launch { observeToday.follow() }
            runCurrent()
            assertEquals(LocalDate.of(2026, 12, 31), observeToday().value)
            time = time.plusSeconds(30)
            advanceTimeBy(Duration.ofSeconds(30).toMillis())
            runCurrent()
            assertEquals(LocalDate.of(2027, 1, 1), observeToday().value)
            following.cancel()
        }

    @Test
    fun aReturnReadsTheClockAtOnce() =
        runTest {
            val observeToday = ObserveTodayUseCase(clock)
            // Set back while the app was away, as a change of clock or time zone does.
            time = LocalDateTime.of(2025, 6, 1, 12, 0)
            assertEquals(LocalDate.of(2026, 12, 31), observeToday().value)
            val following = launch { observeToday.follow() }
            runCurrent()
            assertEquals(LocalDate.of(2025, 6, 1), observeToday().value)
            following.cancel()
        }

    @Test
    fun aClockChangedWhileFollowingIsSeenWithinAMinute() =
        runTest {
            time = LocalDateTime.of(2026, 3, 12, 8, 0)
            val observeToday = ObserveTodayUseCase(clock)
            val following = launch { observeToday.follow() }
            runCurrent()
            time = time.plusDays(2)
            advanceTimeBy(60_000)
            runCurrent()
            assertEquals(LocalDate.of(2026, 3, 14), observeToday().value)
            following.cancel()
        }
}
