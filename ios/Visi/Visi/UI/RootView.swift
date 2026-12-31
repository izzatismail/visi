import SwiftUI

/// Holds the navigation stack. The Month screen is its root.
struct RootView: View {
    @State private var month: MonthViewModel

    init(container: AppContainer) {
        _month = State(initialValue: MonthViewModel(getCurrentMonth: container.getCurrentMonth))
    }

    var body: some View {
        NavigationStack {
            MonthScreen(viewModel: month)
                .toolbarVisibility(.hidden, for: .navigationBar)
        }
    }
}
