package com.izzatismail.visi.domain.model

/** One month of one year. [month] runs from 1 (January) to 12 (December). */
data class CalendarMonth(
    val year: Int,
    val month: Int,
) {
    init {
        require(month in 1..12) { "month must be 1 to 12" }
    }
}
