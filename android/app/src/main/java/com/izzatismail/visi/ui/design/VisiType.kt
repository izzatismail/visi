package com.izzatismail.visi.ui.design

import android.content.res.AssetManager
import androidx.compose.runtime.Immutable
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.sp

/** One app text style as written in the design system: size and line height in sp, and the weight. */
data class TextToken(
    val size: Int,
    val line: Int,
    val weight: Int,
)

/** `text.*` */
object VisiTextTokens {
    val display = TextToken(24, 30, 700)
    val goal = TextToken(18, 24, 600)
    val goalTile = TextToken(14, 18, 600)
    val title = TextToken(22, 28, 700)
    val heading = TextToken(18, 24, 600)
    val body = TextToken(16, 24, 400)
    val label = TextToken(14, 20, 600)
    val caption = TextToken(12, 16, 500)
}

@Immutable
data class VisiTextStyles(
    val display: TextStyle,
    val goal: TextStyle,
    val goalTile: TextStyle,
    val title: TextStyle,
    val heading: TextStyle,
    val body: TextStyle,
    val label: TextStyle,
    val caption: TextStyle,
)

fun visiTextStyles(family: FontFamily): VisiTextStyles {
    fun style(token: TextToken) =
        TextStyle(
            fontFamily = family,
            fontSize = token.size.sp,
            lineHeight = token.line.sp,
            // Every line, also a single one, has the token's height with the text in its middle.
            lineHeightStyle = LineHeightStyle(LineHeightStyle.Alignment.Center, LineHeightStyle.Trim.None),
            fontWeight = FontWeight(token.weight),
        )
    return with(VisiTextTokens) {
        VisiTextStyles(
            display = style(display),
            goal = style(goal),
            goalTile = style(goalTile),
            title = style(title),
            heading = style(heading),
            body = style(body),
            label = style(label),
            caption = style(caption),
        )
    }
}

/** The app font, Plus Jakarta Sans, from the shared files (GEN-8, ADR-001). Theme fonts are for videos only. */
fun appFontFamily(assets: AssetManager): FontFamily {
    fun font(
        name: String,
        weight: FontWeight,
    ) = Font("plus-jakarta-sans/PlusJakartaSans-$name.ttf", assets, weight)
    return FontFamily(
        font("Regular", FontWeight.Normal),
        font("Medium", FontWeight.Medium),
        font("SemiBold", FontWeight.SemiBold),
        font("Bold", FontWeight.Bold),
    )
}
