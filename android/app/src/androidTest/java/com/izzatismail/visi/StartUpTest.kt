package com.izzatismail.visi

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.izzatismail.visi.ui.month.monthNameRes
import org.junit.Rule
import org.junit.Test
import java.time.LocalDate

class StartUpTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    @Test
    fun opensOnTheCurrentMonth() {
        val today = LocalDate.now()
        val monthName = rule.activity.getString(monthNameRes(today.monthValue))
        rule.onNodeWithText(today.year.toString()).assertIsDisplayed()
        rule.onNodeWithText(monthName).assertIsDisplayed()
    }
}
