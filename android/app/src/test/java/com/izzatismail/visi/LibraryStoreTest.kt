package com.izzatismail.visi

import com.izzatismail.visi.data.library.FolderSync
import java.io.File

class LibraryStoreTest : LibraryStoreCases() {
    override val realSync = FolderSync { true }

    override fun fixture(path: String): ByteArray = File("../../shared/fixtures", path).readBytes()
}
