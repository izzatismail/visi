package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

/** A button in a banner or dialog: its words and what it does. */
data class VisiAction(
    val label: String,
    val onClick: () -> Unit,
)

/**
 * A message in the page, information or error, with its actions. A banner that can be dismissed has an action for
 * that, such as "Not now". TalkBack announces the message when it appears.
 */
@Composable
fun VisiBanner(
    message: String,
    modifier: Modifier = Modifier,
    error: Boolean = false,
    actions: List<VisiAction> = emptyList(),
) {
    val colors = VisiTheme.colors
    val shape = RoundedCornerShape(VisiRadius.card)
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .background(colors.surface, shape)
                .border(VisiSize.cardBorder, if (error) colors.danger else colors.outline, shape)
                .padding(horizontal = VisiSpace.m, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(VisiSpace.xs),
    ) {
        Text(
            message,
            color = colors.text,
            style = VisiTheme.text.body,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
        if (actions.isNotEmpty()) {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(VisiSpace.m)) {
                actions.forEach { action ->
                    Box(
                        modifier =
                            Modifier
                                .widthIn(min = VisiSize.touch)
                                .heightIn(min = VisiSize.touch)
                                .clip(VisiRadius.button)
                                .clickable(role = Role.Button, onClick = action.onClick)
                                .padding(horizontal = VisiSpace.xs),
                        contentAlignment = Alignment.CenterStart,
                    ) {
                        Text(action.label, color = colors.primary, style = VisiTheme.text.label)
                    }
                }
            }
        }
    }
}
