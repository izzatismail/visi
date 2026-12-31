package com.izzatismail.visi.ui.design

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/** The shared artwork file, shared/artwork/artwork.json. Both apps draw from the same path data. */
@Serializable
data class Artwork(
    val about: String,
    val version: Int,
    val strokeWidth: Float,
    val landscape: Landscape,
    val motifs: Map<String, StrokedArt>,
    val badge: Badge,
    val icons: Map<String, StrokedArt>,
) {
    fun motif(motif: Motif): StrokedArt = motifs.getValue(motif.key)

    fun icon(icon: VisiIconName): StrokedArt = icons.getValue(icon.key)

    @Serializable
    data class Landscape(
        val about: String,
        val sunDiameter: Float,
        val sunPlacements: Map<String, Point>,
        val hill: String,
        val path: String,
    ) {
        fun sun(placement: SunPlacement): Point = sunPlacements.getValue(placement.key)
    }

    @Serializable
    data class Point(
        val x: Float,
        val y: Float,
    )

    /** Outline art in a square of [size] units; [cap] is "round" or "butt". */
    @Serializable
    data class StrokedArt(
        val size: Float,
        val cap: String,
        val paths: List<String>,
    )

    @Serializable
    data class Badge(
        val about: String,
        val sizes: List<Int>,
        val borderWidth: Float,
        val icon: String,
    )

    companion object {
        const val ASSET = "artwork.json"

        fun parse(json: String): Artwork = Json.decodeFromString(serializer(), json)
    }
}

/** Category art: one motif for each of the eight categories and a neutral one (PHO-10, GEN-7). */
enum class Motif(
    val key: String,
) {
    Health("health"),
    Career("career"),
    Money("money"),
    Family("family"),
    Learning("learning"),
    Travel("travel"),
    Personal("personal"),
    Other("other"),
    Neutral("neutral"),
}

enum class VisiIconName(
    val key: String,
) {
    Plus("plus"),
    Right("right"),
    Circle("circle"),
    Check("check"),
    Partly("partly"),
}

/** Where the sun sits, which differs by the kind of slot in the mockups. */
enum class SunPlacement(
    val key: String,
) {
    Tile("tile"),
    Single("single"),
    GridTwoTop("gridTwoTop"),
    GridTwoBottom("gridTwoBottom"),
    WidgetSmall("widgetSmall"),
    WidgetMedium("widgetMedium"),
    YearTile("yearTile"),
}
