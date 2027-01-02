package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.repository.Clock
import com.izzatismail.visi.domain.repository.LibraryRepository
import com.izzatismail.visi.domain.repository.LibraryState
import com.izzatismail.visi.domain.rules.LibraryChecks

/**
 * For a phone whose clock was ahead at the first start: when the app opens or returns and the phone's year is before
 * the first year, the first year is lowered to it. It is never raised. It does nothing when the phone's year is before
 * the years a library may start in, as on a phone that has lost its clock, or when the library cannot be loaded.
 */
class LowerFirstYearUseCase(
    private val repository: LibraryRepository,
    private val clock: Clock,
) {
    suspend operator fun invoke() {
        val year = clock.today().year
        if (year < LibraryChecks.FIRST_YEARS.first) return
        val state = repository.state.value ?: repository.load()
        if (state !is LibraryState.Loaded || year >= state.library.firstYear) return
        repository.edit { library ->
            // Lowering the first year also lowers the last year a month may have: no saved month may pass it.
            val lowest = library.months.maxOfOrNull { it.month.year - LibraryChecks.YEARS_AFTER_FIRST } ?: year
            library.copy(firstYear = maxOf(year, lowest).coerceAtMost(library.firstYear))
        }
    }
}
