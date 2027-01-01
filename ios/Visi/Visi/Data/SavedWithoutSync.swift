#if DEBUG
    import os
#endif

/// A document was saved but its folder could not be synced (ADR-003, P3 step 5). Debug builds log a fixed code with
/// no path and nothing of the user's; release builds log nothing. `scripts/check-sources.sh` allows a log call in
/// this file only, and only inside `#if DEBUG`.
nonisolated func reportSavedWithoutSync() {
    #if DEBUG
        Logger().warning("E-SYNC-1")
    #endif
}
