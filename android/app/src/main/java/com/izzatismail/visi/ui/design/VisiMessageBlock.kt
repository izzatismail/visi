package com.izzatismail.visi.ui.design

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp

/** An empty or failed state: art, a title, what it means, and one action such as "Try again". */
@Composable
fun VisiMessageBlock(
    title: String,
    modifier: Modifier = Modifier,
    message: String? = null,
    motif: Motif = Motif.Neutral,
    action: VisiAction? = null,
) {
    Column(
        modifier = modifier.fillMaxWidth().padding(VisiSpace.m),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        CategoryArt(motif, 72.dp)
        Text(
            title,
            color = VisiTheme.colors.text,
            style = VisiTheme.text.heading,
            textAlign = TextAlign.Center,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
        if (message != null) {
            Text(message, color = VisiTheme.colors.textMuted, style = VisiTheme.text.body, textAlign = TextAlign.Center)
        }
        if (action != null) {
            // 200 wide as drawn, wider for a longer label.
            VisiButton(action.label, action.onClick, Modifier.widthIn(min = 200.dp).width(IntrinsicSize.Max))
        }
    }
}
