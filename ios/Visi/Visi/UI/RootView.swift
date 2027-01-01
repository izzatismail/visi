import SwiftUI

/// Holds the navigation stack. The Month screen is its root.
struct RootView: View {
    private let container: AppContainer
    @State private var month: MonthViewModel

    init(container: AppContainer) {
        self.container = container
        _month = State(initialValue: MonthViewModel(getCurrentMonth: container.getCurrentMonth))
    }

    var body: some View {
        NavigationStack {
            MonthScreen(viewModel: month)
                .toolbarVisibility(.hidden, for: .navigationBar)
        }
        .task { container.openLibrary() }
    }
}
