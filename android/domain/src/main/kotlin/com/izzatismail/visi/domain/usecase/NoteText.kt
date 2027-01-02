package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.rules.TextRules
import java.time.LocalDate

/** Why a note may not be saved, or null. [stored] is the text in its stored form. */
internal fun noteRefusal(
    month: CalendarMonth,
    date: LocalDate,
    stored: String,
    today: LocalDate,
): EditRefusal? =
    when {
        !month.hasStartedBy(today) -> EditRefusal.NOT_STARTED
        date.year != month.year || date.monthValue != month.month -> EditRefusal.DATE_OUTSIDE_MONTH
        TextRules.isBlank(stored) -> EditRefusal.BLANK
        !TextRules.fits(stored, TextRules.NOTE_LIMIT) -> EditRefusal.TOO_LONG
        else -> null
    }
