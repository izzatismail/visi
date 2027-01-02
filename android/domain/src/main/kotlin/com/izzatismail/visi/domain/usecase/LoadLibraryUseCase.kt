package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.repository.LibraryRepository

/** Reads the document again: the Retry of "Couldn't load this month". The result shows in [ObserveMonthUseCase]. */
class LoadLibraryUseCase(
    private val repository: LibraryRepository,
) {
    suspend operator fun invoke() {
        repository.load()
    }
}
