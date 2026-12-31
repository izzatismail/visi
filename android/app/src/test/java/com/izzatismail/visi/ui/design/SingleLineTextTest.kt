package com.izzatismail.visi.ui.design

import org.junit.Assert.assertEquals
import org.junit.Test

/** ADR-004 rule 1: what a single-line field holds. */
class SingleLineTextTest {
    @Test
    fun eachLineBreakOrTabBecomesOneSpace() {
        assertEquals("a b c d e f", singleLineText("a\nb\r\nc\rd\te\u2028f"))
        assertEquals("a  b ", singleLineText("a\n\nb\n"))
    }

    @Test
    fun otherTextIsUnchanged() {
        assertEquals(" Lari 5 km ", singleLineText(" Lari 5 km "))
    }
}
