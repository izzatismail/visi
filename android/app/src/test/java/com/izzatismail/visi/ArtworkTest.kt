package com.izzatismail.visi

import com.izzatismail.visi.ui.design.Artwork
import com.izzatismail.visi.ui.design.Motif
import com.izzatismail.visi.ui.design.SunPlacement
import com.izzatismail.visi.ui.design.VisiIconName
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The shared artwork file holds what the app asks for, in the path form both apps can read. */
class ArtworkTest {
    private val artwork = Artwork.parse(File("../../shared/artwork/artwork.json").readText())

    @Test
    fun namesInCodeAndInTheFileAreTheSame() {
        assertEquals(Motif.entries.map { it.key }.toSet(), artwork.motifs.keys)
        assertEquals(VisiIconName.entries.map { it.key }.toSet(), artwork.icons.keys)
        assertEquals(SunPlacement.entries.map { it.key }.toSet(), artwork.landscape.sunPlacements.keys)
        assertTrue(artwork.badge.icon in artwork.icons.keys)
    }

    @Test
    fun pathsUseOnlyAbsoluteMoveLineCurveAndClose() {
        val command = """(M -?\d+(\.\d+)? -?\d+(\.\d+)?|L -?\d+(\.\d+)? -?\d+(\.\d+)?|C( -?\d+(\.\d+)?){6}|Z)"""
        val form = Regex("$command( $command)*")
        val arts = artwork.motifs.values + artwork.icons.values
        val paths = arts.flatMap { it.paths } + artwork.landscape.hill + artwork.landscape.path
        paths.forEach { assertTrue(it, form.matches(it)) }
        arts.forEach { assertTrue(it.cap in setOf("round", "butt")) }
    }
}
