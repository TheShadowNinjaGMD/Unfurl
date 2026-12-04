import SwiftUI

@main
struct UnfurlApp: App {
    var body: some Scene {
        WindowGroup {
            SettingsView()
        }
        .defaultSize(width: 820, height: 600)
    }
}
