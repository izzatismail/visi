package com.izzatismail.visi

import android.content.Context
import com.izzatismail.visi.data.DeviceClock
import com.izzatismail.visi.data.library.LibraryStore
import com.izzatismail.visi.data.library.OsFolderSync
import com.izzatismail.visi.data.reportSavedWithoutSync
import com.izzatismail.visi.domain.usecase.GetCurrentMonthUseCase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import java.io.File

/** Wiring by hand (ADR-002): one container, created at start. */
class AppContainer(
    context: Context,
) {
    private val appScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    val getCurrentMonth = GetCurrentMonthUseCase(DeviceClock)

    val library =
        LibraryStore(
            directory = File(context.filesDir, "library"),
            scope = appScope,
            clock = DeviceClock,
            // Nothing can finish setup yet. The build task that adds setup (B09) has to answer this from its state,
            // or a document missing after setup would be replaced by an empty one.
            setupDone = { false },
            folderSync = OsFolderSync,
            onSavedWithoutSync = ::reportSavedWithoutSync,
        )

    private val opening by lazy {
        appScope.launch {
            library.load()
            library.cleanUpPhotos()
        }
    }

    /**
     * Once per process, when an activity opens: writes the first document if there is none, then removes photo files
     * nothing names.
     */
    fun openLibrary() {
        opening
    }
}
