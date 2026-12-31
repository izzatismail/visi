import SwiftUI
import VisiDesign

@main
struct VisiApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            root.visiCoverRoot()
        }
    }

    @ViewBuilder private var root: some View {
        #if DEBUG
            if let gallery = DesignGallery.fromLaunchArguments() {
                gallery
            } else {
                RootView(container: container)
            }
        #else
            RootView(container: container)
        #endif
    }
}
