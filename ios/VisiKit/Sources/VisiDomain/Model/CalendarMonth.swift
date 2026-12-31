/// One month of one year. `month` runs from 1 (January) to 12 (December).
public struct CalendarMonth: Equatable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        precondition((1...12).contains(month), "month must be 1 to 12")
        self.year = year
        self.month = month
    }
}
