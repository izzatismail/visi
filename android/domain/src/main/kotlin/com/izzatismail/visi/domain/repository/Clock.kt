package com.izzatismail.visi.domain.repository

import java.time.Duration
import java.time.Instant
import java.time.LocalDate

/** The phone's time, behind an interface so tests can fix it. */
interface Clock {
    /** The moment now, for example when a note is created. */
    fun now(): Instant

    /** The date now where the phone is. */
    fun today(): LocalDate

    /** How long until [today] changes where the phone is. */
    fun untilTomorrow(): Duration
}
