import SwiftUI

/// Holds the navigation stack. The Month screen is its root.
struct RootView: View {
    private let container: AppContainer
    @State private var month: MonthViewModel
    @Environment(\.scenePhase) private var scenePhase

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
        // On screen also while inactive, as under Control Centre. Ends in the background, starts again on return.
        .task(id: scenePhase == .background) {
            if scenePhase != .background { await container.whileVisible() }
        }
    }
}
