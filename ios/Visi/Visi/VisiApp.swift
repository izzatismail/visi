import SwiftUI

@main
struct VisiApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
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
}
