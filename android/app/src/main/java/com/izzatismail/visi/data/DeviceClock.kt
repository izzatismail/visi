package com.izzatismail.visi.data

import com.izzatismail.visi.domain.repository.Clock
import java.time.Instant
import java.time.LocalDate

/** The phone's own clock. The time zone is read on every call, so a change of zone is followed. */
object DeviceClock : Clock {
    override fun now(): Instant = Instant.now()

    override fun today(): LocalDate = LocalDate.now()
}
