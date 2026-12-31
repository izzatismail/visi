package com.izzatismail.visi.ui.design

import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color

/** The app colour tokens of docs/02-design/DESIGN-SYSTEM.md. `color.text` there is `text` here, and so on. */
@Immutable
data class VisiColors(
    val background: Color,
    val surface: Color,
    val text: Color,
    val textMuted: Color,
    val primary: Color,
    val onPrimary: Color,
    val outline: Color,
    val danger: Color,
    val slot: Color,
    val onSlot: Color,
    val slotArt: Color,
    val slotLight: Color,
)

val VisiLightColors =
    VisiColors(
        background = Color(0xFFFAFAF8),
        surface = Color(0xFFFFFFFF),
        text = Color(0xFF1B1B1F),
        textMuted = Color(0xFF5C5C66),
        primary = Color(0xFF2F4BC7),
        onPrimary = Color(0xFFFFFFFF),
        outline = Color(0xFF80808A),
        danger = Color(0xFFB3261E),
        slot = Color(0xFFECECE8),
        onSlot = Color(0xFF4A4A53),
        slotArt = Color(0xFFD3D3CF),
        slotLight = Color(0xFFF9F9F7),
    )

val VisiDarkColors =
    VisiColors(
        background = Color(0xFF121316),
        surface = Color(0xFF1E2025),
        text = Color(0xFFF2F2F5),
        textMuted = Color(0xFFB4B6C0),
        primary = Color(0xFFA9B8FF),
        onPrimary = Color(0xFF14205C),
        outline = Color(0xFF7E808C),
        danger = Color(0xFFFFB4AB),
        slot = Color(0xFF2A2D34),
        onSlot = Color(0xFFCBCDD6),
        slotArt = Color(0xFF3B3F49),
        slotLight = Color(0xFF474B56),
    )
