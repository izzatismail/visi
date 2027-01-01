package com.izzatismail.visi.ui.design

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

/** The dimming behind a sheet or dialog, as drawn. */
internal const val VISI_SCRIM_ALPHA = 0.45f

/**
 * A bottom sheet: the system's sheet in the app's colours, with a title and no drag handle. It is closed with
 * back, a tap outside or a swipe down, and its content scrolls at large text sizes.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VisiSheet(
    title: String,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit,
) {
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        modifier = modifier.semantics { paneTitle = title },
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        containerColor = VisiTheme.colors.surface,
        contentColor = VisiTheme.colors.text,
        scrimColor = Color.Black.copy(alpha = VISI_SCRIM_ALPHA),
        dragHandle = null,
    ) {
        Column(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = VisiSpace.m, vertical = 20.dp),
            verticalArrangement = Arrangement.spacedBy(VisiSpace.s),
        ) {
            Text(title, style = VisiTheme.text.heading, modifier = Modifier.semantics { heading() })
            content()
        }
    }
}
