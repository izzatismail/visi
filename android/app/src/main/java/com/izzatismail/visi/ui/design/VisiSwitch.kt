package com.izzatismail.visi.ui.design

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp

/**
 * The switch's picture only, 52 by 32. It is not a control by itself: use [VisiSwitch], or a switch row, which
 * is one target with its label.
 */
@Composable
internal fun SwitchTrack(
    checked: Boolean,
    enabled: Boolean,
    modifier: Modifier = Modifier,
) {
    val colors = VisiTheme.colors
    val knobStart by animateDpAsState(
        targetValue = if (checked) 24.dp else 4.dp,
        animationSpec = tween(VisiMotion.STANDARD_MILLIS),
        label = "knob",
    )
    Box(
        modifier =
            modifier
                // Shown as the design system shows a disabled icon control.
                .alpha(if (enabled) 1f else 0.38f)
                .size(width = 52.dp, height = 32.dp)
                .background(if (checked) colors.primary else colors.surface, VisiRadius.button)
                .border(VisiSize.cardBorder, if (checked) colors.primary else colors.outline, VisiRadius.button),
    ) {
        Box(
            Modifier
                .offset { IntOffset(knobStart.roundToPx(), 4.dp.roundToPx()) }
                .size(24.dp)
                .background(if (checked) colors.onPrimary else colors.outline, CircleShape),
        )
    }
}

/** A switch on its own. Give it a label for TalkBack through [modifier] if no text next to it does. */
@Composable
fun VisiSwitch(
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
) {
    Box(
        modifier =
            modifier
                .size(width = 52.dp, height = VisiSize.touch)
                .toggleable(value = checked, enabled = enabled, role = Role.Switch, onValueChange = onCheckedChange),
        contentAlignment = Alignment.Center,
    ) {
        SwitchTrack(checked, enabled)
    }
}
