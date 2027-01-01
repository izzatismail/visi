package com.izzatismail.visi.ui.design

import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.unit.dp

/** `space.*` */
object VisiSpace {
    val xs = 4.dp
    val s = 8.dp
    val m = 16.dp
    val l = 24.dp
    val xl = 32.dp
    val gridGap = 4.dp
}

/** `radius.*` */
object VisiRadius {
    val card = 12.dp
    val widgetCard = 22.dp
    val photo = 8.dp
    val button = CircleShape
}

/** `size.*` and `elevation.card` */
object VisiSize {
    val touch = 48.dp
    val addButtonHeight = 56.dp
    val addButtonMinWidth = 160.dp
    val cardBorder = 1.dp
}

/** `motion.standard`, in milliseconds. Compose drops animations when the phone's animations are off. */
object VisiMotion {
    const val STANDARD_MILLIS = 250
}
