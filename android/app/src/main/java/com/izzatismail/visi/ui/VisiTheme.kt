package com.izzatismail.visi.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.colorResource
import com.izzatismail.visi.R

/** Background and text colours only, following the phone. The full tokens and text styles come with B02. */
@Composable
fun VisiTheme(content: @Composable () -> Unit) {
    val background = colorResource(R.color.background)
    val text = colorResource(R.color.text)
    val base = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()
    MaterialTheme(
        colorScheme =
            base.copy(
                background = background,
                onBackground = text,
                surface = background,
                onSurface = text,
            ),
        content = content,
    )
}
