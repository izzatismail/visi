package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogWindowProvider

/**
 * A confirm dialog: a title, what happens, the confirming button and a way out, stacked. [destructive] draws the
 * confirming button in the danger colour. [content] holds the choices of a choice dialog.
 */
@Composable
fun VisiDialog(
    title: String,
    message: String,
    confirm: VisiAction,
    dismiss: VisiAction,
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    destructive: Boolean = false,
    content: @Composable ColumnScope.() -> Unit = {},
) {
    Dialog(onDismissRequest = onDismissRequest) {
        val window = (LocalView.current.parent as? DialogWindowProvider)?.window
        SideEffect { window?.setDimAmount(VISI_SCRIM_ALPHA) }
        Column(
            modifier =
                modifier
                    .widthIn(max = 560.dp)
                    .fillMaxWidth()
                    .semantics { paneTitle = title }
                    .background(VisiTheme.colors.surface, RoundedCornerShape(20.dp))
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = VisiSpace.l),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Text(
                title,
                color = VisiTheme.colors.text,
                style = VisiTheme.text.heading,
                modifier = Modifier.semantics { heading() },
            )
            Text(message, color = VisiTheme.colors.textMuted, style = VisiTheme.text.body)
            content()
            VisiButton(
                text = confirm.label,
                onClick = confirm.onClick,
                style = if (destructive) VisiButtonStyle.Destructive else VisiButtonStyle.Primary,
                minHeight = VisiSize.touch,
            )
            VisiButton(
                text = dismiss.label,
                onClick = dismiss.onClick,
                style = VisiButtonStyle.Text,
                minHeight = VisiSize.touch,
            )
        }
    }
}
