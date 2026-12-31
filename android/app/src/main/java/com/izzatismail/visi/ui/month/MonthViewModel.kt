package com.izzatismail.visi.ui.month

import androidx.lifecycle.ViewModel
import com.izzatismail.visi.domain.model.CalendarMonth
import com.izzatismail.visi.domain.usecase.GetCurrentMonthUseCase

class MonthViewModel(
    getCurrentMonth: GetCurrentMonthUseCase,
) : ViewModel() {
    val month: CalendarMonth = getCurrentMonth()
}
