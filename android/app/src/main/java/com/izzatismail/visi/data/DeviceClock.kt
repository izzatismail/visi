package com.izzatismail.visi.data

import com.izzatismail.visi.domain.repository.Clock
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.ZonedDateTime

/** The phone's own clock. The time zone is read on every call, so a change of zone is followed. */
object DeviceClock : Clock {
    override fun now(): Instant = Instant.now()

    override fun today(): LocalDate = LocalDate.now()

    // The start of the next day is not always midnight: a clock change can skip it.
    override fun untilTomorrow(): Duration {
        val now = ZonedDateTime.now()
        return Duration.between(now, now.toLocalDate().plusDays(1).atStartOfDay(now.zone))
    }
}
