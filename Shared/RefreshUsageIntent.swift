import AppIntents
import WidgetKit

struct RefreshUsageIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh Grok Usage"
    static var description = IntentDescription("Fetch the latest weekly usage for the Grok Usage widget.")

    func perform() async throws -> some IntentResult {
        _ = await UsageRefresh.refresh()
        return .result()
    }
}
