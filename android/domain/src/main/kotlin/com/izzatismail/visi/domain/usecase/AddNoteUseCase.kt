package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Note
import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.rules.TextRules
import java.time.LocalDate
import java.util.UUID

/** Adds a dated note to a month that has started (NOTE-1, NOTE-4, MON-6). */
class AddNoteUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
    private val clock: Clock,
    private val newId: () -> String = { UUID.randomUUID().toString() },
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        date: LocalDate,
        text: String,
    ): EditResult {
        val stored = TextRules.storedNote(text)
        noteRefusal(month, date, stored, clock.today())?.let { return EditResult.Refused(it) }
        val note = Note(newId(), date, stored, clock.now())
        return repository.editMonth(month, emptyMonthLayouts) { MonthChange.To(it.copy(notes = it.notes + note)) }
    }
}
