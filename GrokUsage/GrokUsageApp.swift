import BackgroundTasks
import SwiftUI
import UIKit

enum GrokAppLink {
    static let usage = URL(string: "com.grokapp://usage")!

    static func handle(_ url: URL) {
        guard url.scheme == "grokusage", url.host == "grok-usage" else { return }
        // Widget taps launch this app first. Open Grok after the scene is active.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            UIApplication.shared.open(usage)
        }
    }
}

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
                .onOpenURL { url in
                    GrokAppLink.handle(url)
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
