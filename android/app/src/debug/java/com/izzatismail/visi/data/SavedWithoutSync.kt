package com.izzatismail.visi.data

import android.util.Log

/** A fixed code with no path and nothing of the user's (ADR-003, P3 step 5). Release builds log nothing. */
fun reportSavedWithoutSync() {
    Log.w("Visi", "E-SYNC-1")
}
