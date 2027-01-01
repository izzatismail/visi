package com.izzatismail.visi

import java.io.File

class TextFixturesTest : TextFixtureCases() {
    override fun fixture(path: String): ByteArray = File("../../shared/fixtures", path).readBytes()
}
