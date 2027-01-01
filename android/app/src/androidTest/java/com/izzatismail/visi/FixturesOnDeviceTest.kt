package com.izzatismail.visi

import androidx.test.platform.app.InstrumentationRegistry

private fun asset(path: String): ByteArray =
    InstrumentationRegistry
        .getInstrumentation()
        .context.assets
        .open(path)
        .use { it.readBytes() }

class TextFixturesOnDeviceTest : TextFixtureCases() {
    override fun fixture(path: String): ByteArray = asset(path)
}

class LibraryFixturesOnDeviceTest : LibraryFixtureCases() {
    override fun fixture(path: String): ByteArray = asset(path)
}
