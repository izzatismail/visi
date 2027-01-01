package com.izzatismail.visi

import android.app.Application

/** Only activities may cast to this: backup runs use a plain Application up to Android 15. */
class VisiApplication : Application() {
    val container by lazy { AppContainer(this) }
}
