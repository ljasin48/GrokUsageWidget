import BackgroundTasks
import SwiftUI

enum UsageBackgroundRefresh {
    static let identifier = "com.ljasin.GrokUsage.refresh"
    static let interval: TimeInterval = 60 * 60
    static let didRefresh = Notification.Name("com.ljasin.GrokUsage.didRefresh")

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: interval)
        try? BGTaskScheduler.shared.submit(request)
    }

    static func perform() async {
        schedule()
        _ = await UsageRefresh.refresh()
        await MainActor.run {
            NotificationCenter.default.post(name: didRefresh, object: nil)
        }
    }
}

@main
struct GrokUsageApp: App {
    @StateObject private var model = UsageAppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .onAppear {
                    UsageBackgroundRefresh.schedule()
                }
        }
        .backgroundTask(.appRefresh(UsageBackgroundRefresh.identifier)) {
            await UsageBackgroundRefresh.perform()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                UsageBackgroundRefresh.schedule()
            }
        }
    }
}
