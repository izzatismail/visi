package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp

/**
 * A text field with its label, and below it a counter and message, for example "25 / 80" or
 * "0 / 80. Enter a goal to save.". The caller counts and limits the text (ADR-004); without [max] there is no
 * counter. With [error], the border and [message] use the danger colour and TalkBack reads it as an error.
 */
@Composable
fun VisiTextField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    placeholder: String? = null,
    count: Int = 0,
    max: Int? = null,
    message: String? = null,
    error: Boolean = false,
    multiline: Boolean = false,
) {
    val colors = VisiTheme.colors
    val interaction = remember { MutableInteractionSource() }
    val focused by interaction.collectIsFocusedAsState()
    val shape = RoundedCornerShape(VisiRadius.card)
    val border =
        when {
            error -> colors.danger
            focused -> colors.primary
            else -> colors.outline
        }
    val counter = max?.let { "$count / $it" }
    val below = listOfNotNull(counter, message).joinToString(". ").ifEmpty { null }
    BasicTextField(
        value = value,
        onValueChange = onValueChange,
        modifier =
            modifier
                .fillMaxWidth()
                .semantics { if (error && below != null) error(below) },
        textStyle = VisiTheme.text.body.copy(color = colors.text),
        cursorBrush = SolidColor(colors.primary),
        // A single-line field still wraps what is shown; it only has no return key.
        keyboardOptions =
            KeyboardOptions(
                capitalization = KeyboardCapitalization.Sentences,
                imeAction = if (multiline) ImeAction.Default else ImeAction.Done,
            ),
        interactionSource = interaction,
        decorationBox = { field ->
            Column(verticalArrangement = Arrangement.spacedBy(VisiSpace.xs)) {
                Text(label, color = colors.textMuted, style = VisiTheme.text.label)
                Box(
                    Modifier
                        .fillMaxWidth()
                        .heightIn(min = VisiSize.touch)
                        .background(colors.surface, shape)
                        .border(VisiSize.cardBorder, border, shape)
                        .padding(horizontal = VisiSpace.m, vertical = 12.dp),
                ) {
                    if (value.isEmpty() && placeholder != null) {
                        Text(placeholder, color = colors.textMuted, style = VisiTheme.text.body)
                    }
                    field()
                }
                if (below != null) {
                    // In the error state TalkBack reads this line as the error, so not a second time here.
                    val spoken = if (error) Modifier.clearAndSetSemantics {} else Modifier
                    val color = if (error) colors.danger else colors.textMuted
                    Text(below, modifier = spoken, color = color, style = VisiTheme.text.caption)
                }
            }
        },
    )
}
