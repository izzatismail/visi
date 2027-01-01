package com.izzatismail.visi.ui.design

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

enum class VisiButtonStyle { Primary, Secondary, Text, Destructive }

/** Buttons are 52 high on screens and 48 in dialogs, as drawn. */
val VisiButtonHeight = 52.dp

/** The Add button is drawn 200 wide. */
private val AddButtonDrawnWidth = 200.dp

/**
 * A button. [disabledReason] shows above a disabled button and is read with it. While [working] the button keeps
 * its colours, shows a spinner beside [text] (for example "Saving…") and does nothing when tapped.
 */
@Composable
fun VisiButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    style: VisiButtonStyle = VisiButtonStyle.Primary,
    enabled: Boolean = true,
    disabledReason: String? = null,
    working: Boolean = false,
    minHeight: Dp = VisiButtonHeight,
) {
    val colors = VisiTheme.colors
    val reason = disabledReason.takeIf { !enabled }
    val container = if (style == VisiButtonStyle.Primary) colors.primary else Color.Transparent
    val content =
        when (style) {
            VisiButtonStyle.Primary -> colors.onPrimary
            VisiButtonStyle.Secondary -> colors.text
            VisiButtonStyle.Text -> colors.primary
            VisiButtonStyle.Destructive -> colors.danger
        }
    val border =
        when (style) {
            VisiButtonStyle.Secondary -> BorderStroke(VisiSize.cardBorder, colors.outline)
            VisiButtonStyle.Destructive -> BorderStroke(VisiSize.cardBorder, colors.danger)
            else -> null
        }
    Column(modifier, horizontalAlignment = Alignment.CenterHorizontally) {
        if (reason != null) {
            // TalkBack reads the reason with the button, so not a second time here.
            Text(
                reason,
                modifier = Modifier.clearAndSetSemantics {},
                color = colors.textMuted,
                style = VisiTheme.text.caption,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.size(VisiSpace.s))
        }
        Button(
            onClick = onClick,
            modifier =
                Modifier
                    .fillMaxWidth()
                    .heightIn(min = minHeight)
                    .semantics { if (reason != null) stateDescription = reason },
            enabled = enabled && !working,
            shape = VisiRadius.button,
            // A disabled button: slot fill, muted label, no border and no change of opacity.
            colors =
                ButtonDefaults.buttonColors(
                    containerColor = container,
                    contentColor = content,
                    disabledContainerColor = if (working) container else colors.slot,
                    disabledContentColor = if (working) content else colors.textMuted,
                ),
            border = border.takeIf { enabled },
            contentPadding = PaddingValues(horizontal = VisiSpace.m, vertical = VisiSpace.s),
        ) {
            if (working) {
                // The words beside it say what is happening.
                CircularProgressIndicator(
                    Modifier.size(16.dp).clearAndSetSemantics {},
                    color = content,
                    strokeWidth = 2.dp,
                )
                Spacer(Modifier.size(VisiSpace.s))
            }
            Text(text, style = VisiTheme.text.label, textAlign = TextAlign.Center)
        }
    }
}

/** The pinned Add button: 56 high, with a plus. */
@Composable
fun VisiAddButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Button(
        onClick = onClick,
        // Never narrower than the design system's minimum.
        modifier =
            modifier
                .widthIn(min = AddButtonDrawnWidth.coerceAtLeast(VisiSize.addButtonMinWidth))
                .heightIn(min = VisiSize.addButtonHeight),
        shape = VisiRadius.button,
        contentPadding = PaddingValues(horizontal = VisiSpace.l, vertical = VisiSpace.s),
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(VisiSpace.s),
        ) {
            VisiIcon(VisiIconName.Plus, VisiTheme.colors.onPrimary)
            Text(text, style = VisiTheme.text.label)
        }
    }
}
