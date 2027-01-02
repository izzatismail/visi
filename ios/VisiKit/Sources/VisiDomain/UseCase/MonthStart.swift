extension CalendarMonth {
    /// True from the first day of the month on (MON-6).
    func hasStarted(by today: LocalDate) -> Bool {
        (year, month) <= (today.year, today.month)
    }
}
