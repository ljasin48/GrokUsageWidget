import SwiftUI
import WidgetKit

@main
struct GrokUsageWidgetBundle: WidgetBundle {
    var body: some Widget {
        GrokUsageMediumWidget()
    }
}

struct GrokUsageMediumWidget: Widget {
    let kind = "GrokUsageMediumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UsageTimelineProvider()) { entry in
            UsageWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    UsageWidgetBackground()
                }
        }
        .contentMarginsDisabled()
        .configurationDisplayName("Grok Usage")
        .description("Weekly usage, product breakdown, and reset time, like the Grok app.")
        .supportedFamilies([.systemMedium])
    }
}

struct UsageEntry: TimelineEntry {
    let date: Date
    let snapshot: UsageSnapshot
}

struct UsageTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> UsageEntry {
        UsageEntry(date: Date(), snapshot: SampleUsage.snapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (UsageEntry) -> Void) {
        if context.isPreview {
            completion(UsageEntry(date: Date(), snapshot: SampleUsage.snapshot()))
            return
        }
        let snapshot = UsageStore.load() ?? (KeychainStore.isSignedIn ? UsageSnapshot.signedOut : SampleUsage.snapshot())
        completion(UsageEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UsageEntry>) -> Void) {
        Task {
            let snapshot = await UsageRefresh.refresh()
            let entry = UsageEntry(date: Date(), snapshot: snapshot)
            let next = Date().addingTimeInterval(15 * 60)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

struct UsageWidgetEntryView: View {
    var entry: UsageEntry

    var body: some View {
        UsageCardView(snapshot: entry.snapshot, compact: true)
            .padding(.top, 8)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(URL(string: "grokusage://usage"))
    }
}

private struct UsageWidgetBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        UsageTheme.background(scheme)
    }
}
