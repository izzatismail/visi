package com.izzatismail.visi

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.Dp
import com.izzatismail.visi.ui.design.TextToken
import com.izzatismail.visi.ui.design.VisiColors
import com.izzatismail.visi.ui.design.VisiDarkColors
import com.izzatismail.visi.ui.design.VisiLightColors
import com.izzatismail.visi.ui.design.VisiMotion
import com.izzatismail.visi.ui.design.VisiRadius
import com.izzatismail.visi.ui.design.VisiSize
import com.izzatismail.visi.ui.design.VisiSpace
import com.izzatismail.visi.ui.design.VisiTextTokens
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The token values in code are the ones written in DESIGN-SYSTEM.md (plan B02). */
class DesignTokensTest {
    // Unit tests run with the module folder as the working directory.
    private val document = File("../../docs/02-design/DESIGN-SYSTEM.md").readText()

    /** The cells of every table row under the heading, up to the next heading of the same or a higher level. */
    private fun rows(heading: String): List<List<String>> {
        val level = heading.takeWhile { it == '#' }.length
        val lines = document.lines()
        val start = lines.indexOfFirst { it.startsWith(heading) }
        check(start >= 0) { "No heading $heading" }
        return lines
            .drop(start + 1)
            .takeWhile { line -> !(line.startsWith("#") && line.takeWhile { it == '#' }.length <= level) }
            .filter { it.startsWith("| `") }
            .map { line -> line.trim('|').split("|").map { it.trim() } }
    }

    private fun Color.hex() = "#%06X".format(toArgb() and 0xFFFFFF)

    private fun VisiColors.named() =
        mapOf(
            "background" to background,
            "surface" to surface,
            "text" to text,
            "textMuted" to textMuted,
            "primary" to primary,
            "onPrimary" to onPrimary,
            "outline" to outline,
            "danger" to danger,
            "slot" to slot,
            "onSlot" to onSlot,
            "slotArt" to slotArt,
            "slotLight" to slotLight,
        ).mapValues { it.value.hex() }

    @Test
    fun appColoursMatchTheDesignSystem() {
        val rows = rows("## App colour")

        fun column(index: Int) =
            rows
                .filter { it[0].startsWith("`color.") }
                .associate { it[0].trim('`').removePrefix("color.") to it[index] }
        assertEquals(column(2), VisiLightColors.named())
        assertEquals(column(3), VisiDarkColors.named())
    }

    @Test
    fun windowColourMatchesTheToken() {
        for ((folder, colors) in listOf("values" to VisiLightColors, "values-night" to VisiDarkColors)) {
            val xml = File("src/main/res/$folder/colors.xml").readText()
            val found =
                Regex("""<color name="(\w+)">#FF([0-9A-F]{6})</color>""")
                    .findAll(xml)
                    .associate { it.groupValues[1] to "#" + it.groupValues[2] }
            assertEquals(colors.named().filterKeys { it == "background" }, found)
        }
    }

    @Test
    fun appTextStylesMatchTheDesignSystem() {
        val expected =
            rows("### App and widget").associate { row ->
                val (size, line) = row[1].split("/").map { it.trim().toInt() }
                row[0].trim('`').removePrefix("text.") to TextToken(size, line, row[2].toInt())
            }
        val actual =
            with(VisiTextTokens) {
                mapOf(
                    "display" to display,
                    "goal" to goal,
                    "goalTile" to goalTile,
                    "title" to title,
                    "heading" to heading,
                    "body" to body,
                    "label" to label,
                    "caption" to caption,
                )
            }
        assertEquals(expected, actual)
    }

    @Test
    fun spacingShapeAndSizeMatchTheDesignSystem() {
        val values = rows("## Spacing, shape, size").associate { it[0] to it[1] }

        fun numbers(value: String) = Regex("""\d+""").findAll(value).map { it.value.toInt() }.toList()

        fun Dp.whole() = value.toInt()

        assertEquals(
            numbers(values.getValue("`space.xs`, `s`, `m`, `l`, `xl`")),
            with(VisiSpace) { listOf(xs, s, m, l, xl).map { it.whole() } },
        )
        assertEquals(numbers(values.getValue("`space.gridGap`")), listOf(VisiSpace.gridGap.whole()))
        assertEquals(
            numbers(values.getValue("`radius.card`")),
            listOf(VisiRadius.card.whole(), VisiRadius.widgetCard.whole()),
        )
        assertEquals(numbers(values.getValue("`radius.photo`")), listOf(VisiRadius.photo.whole()))
        assertEquals("full", values.getValue("`radius.button`"))
        assertEquals(numbers(values.getValue("`size.touch`")), listOf(VisiSize.touch.whole()))
        assertEquals(
            numbers(values.getValue("`size.addButton`")),
            listOf(VisiSize.addButtonHeight.whole(), VisiSize.addButtonMinWidth.whole()),
        )
        assertEquals(numbers(values.getValue("`elevation.card`")), listOf(VisiSize.cardBorder.whole()))
        assertEquals(numbers(values.getValue("`motion.standard`")), listOf(VisiMotion.STANDARD_MILLIS))
        // Every row is covered above: a new token in the document fails here.
        assertEquals(9, values.size)
    }
}
