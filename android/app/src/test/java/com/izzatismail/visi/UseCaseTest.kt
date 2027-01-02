package com.izzatismail.visi

import com.izzatismail.visi.data.library.FilePresence
import com.izzatismail.visi.data.library.FolderSync

class UseCaseTest : UseCaseCases() {
    override val realSync = FolderSync { true }

    override val realPresence = FilePresence { it.exists() }
}
