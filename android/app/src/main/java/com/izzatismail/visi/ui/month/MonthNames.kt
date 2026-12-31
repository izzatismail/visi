package com.izzatismail.visi.ui.month

import androidx.annotation.StringRes
import com.izzatismail.visi.R

/** Our own month names, so both apps show the same words whatever the phone provides. */
private val monthNames =
    listOf(
        R.string.month_january,
        R.string.month_february,
        R.string.month_march,
        R.string.month_april,
        R.string.month_may,
        R.string.month_june,
        R.string.month_july,
        R.string.month_august,
        R.string.month_september,
        R.string.month_october,
        R.string.month_november,
        R.string.month_december,
    )

/** [month] runs from 1 to 12. */
@StringRes
fun monthNameRes(month: Int): Int = monthNames[month - 1]
