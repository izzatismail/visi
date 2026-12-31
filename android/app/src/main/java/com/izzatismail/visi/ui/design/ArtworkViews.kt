package com.izzatismail.visi.ui.design

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** A path from the artwork file, with x and y scaled. */
internal fun scaledPath(
    data: String,
    scaleX: Float,
    scaleY: Float,
): Path {
    val path = PathParser().parsePathString(data).toPath()
    path.transform(Matrix().apply { scale(scaleX, scaleY) })
    return path
}

/** The greyed landscape of an empty slot (PHO-6). It is decoration: the slot that holds it carries the label. */
@Composable
fun PlaceholderLandscape(
    placement: SunPlacement,
    modifier: Modifier = Modifier,
) {
    val colors = VisiTheme.colors
    val landscape = VisiTheme.artwork.landscape
    val sun = landscape.sun(placement)
    Spacer(
        // The paths are parsed once for each size, not on each frame.
        modifier.clipToBounds().drawWithCache {
            val radius = landscape.sunDiameter * size.minDimension / 2
            val centre = Offset(sun.x * size.width + radius, sun.y * size.height + radius)
            val hill = scaledPath(landscape.hill, size.width, size.height)
            val path = scaledPath(landscape.path, size.width, size.height)
            onDrawBehind {
                drawRect(colors.slot)
                drawCircle(colors.slotLight, radius, centre)
                drawPath(hill, colors.slotArt)
                drawPath(path, colors.slotLight)
            }
        },
    )
}

@Composable
private fun StrokedArtwork(
    art: Artwork.StrokedArt,
    size: Dp,
    color: Color,
    modifier: Modifier = Modifier,
) {
    val strokeWidth = VisiTheme.artwork.strokeWidth.dp
    val cap = if (art.cap == "round") StrokeCap.Round else StrokeCap.Butt
    Spacer(
        modifier.size(size).drawWithCache {
            // The line keeps its width at every size; only the shape scales.
            val scale = this.size.width / art.size
            // Mitred corners with a limit of 4, as the design file's exports have them.
            val stroke = Stroke(width = strokeWidth.toPx(), miter = 4f, cap = cap, join = StrokeJoin.Miter)
            val paths = art.paths.map { scaledPath(it, scale, scale) }
            onDrawBehind { paths.forEach { drawPath(it, color, style = stroke) } }
        },
    )
}

@Composable
fun CategoryArt(
    motif: Motif,
    size: Dp,
    modifier: Modifier = Modifier,
    color: Color = VisiTheme.colors.onSlot,
) {
    StrokedArtwork(VisiTheme.artwork.motif(motif), size, color, modifier)
}

/** A decorative icon: whatever holds it carries the meaning for screen readers. */
@Composable
fun VisiIcon(
    icon: VisiIconName,
    color: Color,
    modifier: Modifier = Modifier,
    size: Dp = 24.dp,
) {
    StrokedArtwork(VisiTheme.artwork.icon(icon), size, color, modifier)
}

/** The "+" badge of an empty slot, 32 to 48 across. A mark only: the whole slot is the target. */
@Composable
fun AddBadge(
    size: Dp,
    modifier: Modifier = Modifier,
) {
    val badge = VisiTheme.artwork.badge
    Box(
        modifier =
            modifier
                .size(size)
                .background(VisiTheme.colors.surface, CircleShape)
                .border(badge.borderWidth.dp, VisiTheme.colors.onSlot, CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        VisiIcon(VisiIconName.Plus, VisiTheme.colors.text)
    }
}
