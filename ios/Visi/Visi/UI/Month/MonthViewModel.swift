import Observation
import VisiDomain

@Observable
final class MonthViewModel {
    let month: CalendarMonth

    init(getCurrentMonth: GetCurrentMonthUseCase) {
        month = getCurrentMonth()
    }
}
