package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign

/** One choice of a set, such as a category. TalkBack says whether it is selected. */
@Composable
fun VisiChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = VisiTheme.colors
    Box(
        modifier =
            modifier
                .heightIn(min = VisiSize.touch)
                .clip(VisiRadius.button)
                .background(if (selected) colors.primary else Color.Transparent)
                .border(VisiSize.cardBorder, if (selected) colors.primary else colors.outline, VisiRadius.button)
                .selectable(selected = selected, role = Role.RadioButton, onClick = onClick)
                .padding(horizontal = VisiSpace.m, vertical = VisiSpace.s),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            label,
            color = if (selected) colors.onPrimary else colors.text,
            style = VisiTheme.text.label,
            textAlign = TextAlign.Center,
        )
    }
}

/** A chip that does something when tapped, such as a note prompt. */
@Composable
fun VisiPromptChip(
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Box(
        modifier =
            modifier
                .heightIn(min = VisiSize.touch)
                .clip(VisiRadius.button)
                .border(VisiSize.cardBorder, VisiTheme.colors.outline, VisiRadius.button)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(horizontal = VisiSpace.m, vertical = VisiSpace.s),
        contentAlignment = Alignment.Center,
    ) {
        Text(label, color = VisiTheme.colors.text, style = VisiTheme.text.label, textAlign = TextAlign.Center)
    }
}

/** The month's result, or "Set result". All results look alike and are told apart by icon and word (REC-9). */
@Composable
fun VisiResultChip(
    icon: VisiIconName,
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = VisiTheme.colors
    Row(
        modifier =
            modifier
                .heightIn(min = VisiSize.touch)
                .clip(VisiRadius.button)
                .background(colors.surface)
                .border(VisiSize.cardBorder, colors.outline, VisiRadius.button)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(horizontal = VisiSpace.m, vertical = VisiSpace.s),
        horizontalArrangement = Arrangement.spacedBy(VisiSpace.s),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        VisiIcon(icon, colors.text)
        Text(label, color = colors.text, style = VisiTheme.text.label)
    }
}
