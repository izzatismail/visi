package com.izzatismail.visi.domain.usecase

/** What became of a change the user asked for. It holds fixed values only, nothing of the user's (PRI-3). */
sealed interface EditResult {
    /** Committed, or there was nothing to change. */
    data object Saved : EditResult

    /** Not done, and nothing was written. */
    data class Refused(
        val reason: EditRefusal,
    ) : EditResult

    /** The document could not be read or written: "save failed". The stored document is as it was. */
    data object Failed : EditResult
}

enum class EditRefusal {
    /** The text is empty or only spaces and line breaks (MON-13, NOTE-5). */
    BLANK,

    /** The text is over its limit (MON-12, NOTE-5). */
    TOO_LONG,

    /** Notes and results open when the month starts (MON-6). */
    NOT_STARTED,

    /** A result needs a goal (MON-7). */
    NO_GOAL,

    /** The note is not there any more. */
    NOT_FOUND,

    /** A note's date lies inside its month (NOTE-4). */
    DATE_OUTSIDE_MONTH,

    /** The changed library breaks another rule of the document, for example a month before the first year. */
    BREAKS_RULE,
}
