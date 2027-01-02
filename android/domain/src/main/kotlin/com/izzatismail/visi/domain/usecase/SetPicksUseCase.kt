package com.izzatismail.visi.domain.usecase

import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.model.Layout
import com.izzatismail.visi.domain.repository.LibraryRepository

/**
 * Sets which of the month's photos a layout shows, in the order given (PHO-4). More than the layout holds, a photo
 * twice or one the month does not have is refused by the document checks.
 */
class SetPicksUseCase(
    private val repository: LibraryRepository,
    private val emptyMonthLayouts: EmptyMonthLayouts,
) {
    suspend operator fun invoke(
        month: CalendarMonth,
        layout: Layout,
        photoIds: List<String>,
    ): EditResult {
        // The single view holds one ID, not a list, so a second one cannot reach the checks.
        if (photoIds.size > layout.picks) return EditResult.Refused(EditRefusal.BREAKS_RULE)
        val ids = photoIds.toList()
        return repository.editMonth(month, emptyMonthLayouts) {
            val picks =
                when (layout) {
                    Layout.SINGLE -> it.picks.copy(single = ids.firstOrNull())
                    Layout.GRID2 -> it.picks.copy(grid2 = ids)
                    Layout.GRID3 -> it.picks.copy(grid3 = ids)
                }
            // Checked here too: a month with nothing in it is left out before the document checks could see it.
            if (it.photos.map { photo -> photo.id }.containsAll(ids)) {
                MonthChange.To(it.copy(picks = picks))
            } else {
                MonthChange.Refuse(EditRefusal.BREAKS_RULE)
            }
        }
    }
}
