package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.disabled
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

private val RowHeight = 56.dp

private fun Modifier.rowShape() = fillMaxWidth().heightIn(min = RowHeight).clip(RoundedCornerShape(VisiRadius.card))

@Composable
private fun RowContent(
    label: String,
    hint: String?,
    modifier: Modifier,
    destructive: Boolean = false,
    trailing: @Composable () -> Unit = {},
) {
    Row(
        modifier = modifier.padding(horizontal = VisiSpace.m, vertical = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.m),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            val color = if (destructive) VisiTheme.colors.danger else VisiTheme.colors.text
            Text(label, color = color, style = VisiTheme.text.body)
            if (hint != null) Text(hint, color = VisiTheme.colors.textMuted, style = VisiTheme.text.caption)
        }
        trailing()
    }
}

/** A row that opens something. When disabled it has no chevron, and [hint] says why. */
@Composable
fun VisiLinkRow(
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    hint: String? = null,
    enabled: Boolean = true,
    destructive: Boolean = false,
) {
    val state =
        if (enabled) {
            Modifier.clickable(role = Role.Button, onClick = onClick)
        } else {
            Modifier.semantics(mergeDescendants = true) { disabled() }
        }
    RowContent(
        label = label,
        hint = hint,
        modifier = modifier.rowShape().background(VisiTheme.colors.surface).then(state),
        destructive = destructive,
    ) {
        if (enabled) VisiIcon(VisiIconName.Right, VisiTheme.colors.text)
    }
}

/** A label with its current value, such as "Time, 8:00 pm". Tappable when [onClick] is given. */
@Composable
fun VisiValueRow(
    label: String,
    value: String,
    modifier: Modifier = Modifier,
    hint: String? = null,
    onClick: (() -> Unit)? = null,
) {
    val state =
        if (onClick != null) {
            Modifier.clickable(role = Role.Button, onClick = onClick)
        } else {
            Modifier.semantics(mergeDescendants = true) {}
        }
    RowContent(label, hint, modifier.rowShape().background(VisiTheme.colors.surface).then(state)) {
        Text(value, color = VisiTheme.colors.textMuted, style = VisiTheme.text.label)
    }
}

/** A setting that is on or off. The whole row is the switch, so TalkBack reads one control. */
@Composable
fun VisiSwitchRow(
    label: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    hint: String? = null,
    enabled: Boolean = true,
) {
    RowContent(
        label = label,
        hint = hint,
        modifier =
            modifier
                .rowShape()
                .background(VisiTheme.colors.surface)
                .toggleable(value = checked, enabled = enabled, role = Role.Switch, onValueChange = onCheckedChange),
    ) {
        SwitchTrack(checked, enabled)
    }
}

/** A note in the month's list: its date and its text. */
@Composable
fun VisiNoteRow(
    date: String,
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier =
            modifier
                .rowShape()
                .background(VisiTheme.colors.surface)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(horizontal = VisiSpace.m, vertical = VisiSpace.m),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(date, color = VisiTheme.colors.textMuted, style = VisiTheme.text.caption)
        Text(text, color = VisiTheme.colors.text, style = VisiTheme.text.body, modifier = Modifier.weight(1f))
    }
}
