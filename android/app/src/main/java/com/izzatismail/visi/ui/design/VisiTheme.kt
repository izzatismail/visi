package com.izzatismail.visi.ui.design

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.platform.LocalContext

private val LocalVisiColors = staticCompositionLocalOf { VisiLightColors }
private val LocalVisiText = staticCompositionLocalOf<VisiTextStyles> { error("No VisiTheme") }
private val LocalArtwork = staticCompositionLocalOf<Artwork> { error("No VisiTheme") }

object VisiTheme {
    val colors: VisiColors
        @Composable @ReadOnlyComposable
        get() = LocalVisiColors.current

    val text: VisiTextStyles
        @Composable @ReadOnlyComposable
        get() = LocalVisiText.current

    val artwork: Artwork
        @Composable @ReadOnlyComposable
        get() = LocalArtwork.current
}

/** One look, light or dark following the phone, with no setting in the app (THM-7). */
@Composable
fun VisiTheme(content: @Composable () -> Unit) {
    val assets = LocalContext.current.assets
    val dark = isSystemInDarkTheme()
    val colors = if (dark) VisiDarkColors else VisiLightColors
    val family = remember(assets) { appFontFamily(assets) }
    val text = remember(family) { visiTextStyles(family) }
    val artwork =
        remember(assets) {
            Artwork.parse(assets.open(Artwork.ASSET).bufferedReader().use { it.readText() })
        }
    CompositionLocalProvider(
        LocalVisiColors provides colors,
        LocalVisiText provides text,
        LocalArtwork provides artwork,
    ) {
        // Material 3 is only a base: its own colours and styles are replaced with the tokens.
        MaterialTheme(
            colorScheme = materialColors(colors, dark),
            typography =
                Typography(
                    titleLarge = text.title,
                    titleMedium = text.heading,
                    bodyLarge = text.body,
                    bodyMedium = text.body,
                    bodySmall = text.caption,
                    labelLarge = text.label,
                    labelMedium = text.caption,
                ),
            content = content,
        )
    }
}

private fun materialColors(
    colors: VisiColors,
    dark: Boolean,
) = (if (dark) darkColorScheme() else lightColorScheme()).copy(
    primary = colors.primary,
    onPrimary = colors.onPrimary,
    background = colors.background,
    onBackground = colors.text,
    surface = colors.background,
    onSurface = colors.text,
    surfaceVariant = colors.slot,
    onSurfaceVariant = colors.textMuted,
    surfaceContainerLow = colors.surface,
    surfaceContainer = colors.surface,
    surfaceContainerHigh = colors.surface,
    outline = colors.outline,
    error = colors.danger,
)
