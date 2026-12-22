import SwiftUI

@main
struct GrokUsageApp: App {
    @StateObject private var model = UsageAppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
        }
    }
}
