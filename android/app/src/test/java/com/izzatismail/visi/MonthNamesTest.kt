package com.izzatismail.visi

import com.izzatismail.visi.ui.month.monthNameRes
import org.junit.Assert.assertEquals
import org.junit.Test

class MonthNamesTest {
    @Test
    fun everyMonthHasItsOwnName() {
        assertEquals(12, (1..12).map(::monthNameRes).toSet().size)
        assertEquals(R.string.month_january, monthNameRes(1))
        assertEquals(R.string.month_december, monthNameRes(12))
    }
}
