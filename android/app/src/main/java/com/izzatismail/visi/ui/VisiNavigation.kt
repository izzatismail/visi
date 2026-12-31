package com.izzatismail.visi.ui

import androidx.compose.runtime.Composable
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.navigation3.rememberViewModelStoreNavEntryDecorator
import androidx.lifecycle.viewmodel.viewModelFactory
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import com.izzatismail.visi.AppContainer
import com.izzatismail.visi.ui.month.MonthScreen
import com.izzatismail.visi.ui.month.MonthViewModel
import kotlinx.serialization.Serializable

@Serializable
data object MonthRoute : NavKey

@Composable
fun VisiNavigation(container: AppContainer) {
    val backStack = rememberNavBackStack(MonthRoute)
    NavDisplay(
        backStack = backStack,
        onBack = { backStack.removeLastOrNull() },
        entryDecorators =
            listOf(
                rememberSaveableStateHolderNavEntryDecorator(),
                rememberViewModelStoreNavEntryDecorator(),
            ),
        entryProvider =
            entryProvider {
                entry<MonthRoute> {
                    val viewModel =
                        viewModel<MonthViewModel>(
                            factory = viewModelFactory { initializer { MonthViewModel(container.getCurrentMonth) } },
                        )
                    MonthScreen(viewModel)
                }
            },
    )
}
