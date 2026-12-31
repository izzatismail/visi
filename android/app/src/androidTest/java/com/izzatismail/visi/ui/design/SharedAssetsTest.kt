package com.izzatismail.visi.ui.design

import android.graphics.Typeface
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Test

/** The shared fonts and artwork are in the built app and load (plan B02, ADR-001 test 5). */
class SharedAssetsTest {
    private val assets = InstrumentationRegistry.getInstrumentation().targetContext.assets

    @Test
    fun everyFontLoads() {
        val fonts =
            listOf("plus-jakarta-sans", "fraunces", "space-grotesk").flatMap { folder ->
                assets
                    .list(folder)
                    .orEmpty()
                    .filter { it.endsWith(".ttf") }
                    .map { "$folder/$it" }
            }
        assertEquals(
            listOf(
                "plus-jakarta-sans/PlusJakartaSans-Bold.ttf",
                "plus-jakarta-sans/PlusJakartaSans-Medium.ttf",
                "plus-jakarta-sans/PlusJakartaSans-Regular.ttf",
                "plus-jakarta-sans/PlusJakartaSans-SemiBold.ttf",
                "fraunces/Fraunces9pt-SemiBold.ttf",
                "space-grotesk/SpaceGrotesk-Bold.ttf",
                "space-grotesk/SpaceGrotesk-Medium.ttf",
            ),
            fonts,
        )
        // createFromAsset throws if a file is not a font.
        fonts.forEach { assertNotEquals(it, Typeface.DEFAULT, Typeface.createFromAsset(assets, it)) }
    }

    @Test
    fun everyFontLicenceIsInTheApp() {
        listOf("plus-jakarta-sans", "fraunces", "space-grotesk").forEach { folder ->
            val licence = assets.open("$folder/OFL.txt").bufferedReader().use { it.readText() }
            assertFalse(folder, "SIL OPEN FONT LICENSE" !in licence)
        }
    }

    @Test
    fun everyArtworkPathCanBeDrawn() {
        val artwork = Artwork.parse(assets.open(Artwork.ASSET).bufferedReader().use { it.readText() })
        val arts = artwork.motifs.values + artwork.icons.values
        val paths = arts.flatMap { it.paths } + artwork.landscape.hill + artwork.landscape.path
        paths.forEach { assertFalse(it, scaledPath(it, 1f, 1f).isEmpty) }
    }
}
