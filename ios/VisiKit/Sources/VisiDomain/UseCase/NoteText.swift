/// Why a note may not be saved, or nil. `stored` is the text in its stored form.
func noteRefusal(month: CalendarMonth, date: LocalDate, stored: String, today: LocalDate) -> EditRefusal? {
    if !month.hasStarted(by: today) { return .notStarted }
    if date.year != month.year || date.month != month.month { return .dateOutsideMonth }
    if TextRules.isBlank(stored) { return .blank }
    if !TextRules.fits(stored, limit: TextRules.noteLimit) { return .tooLong }
    return nil
}
