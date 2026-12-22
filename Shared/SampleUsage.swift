import Foundation

enum SampleUsage {
    /// Labeled preview data shaped like the Grok app Usage screen, including a Grok Bot slice.
    static func snapshot(now: Date = Date()) -> UsageSnapshot {
        let reset = Calendar.current.date(byAdding: .day, value: 4, to: now) ?? now.addingTimeInterval(4 * 24 * 3600)
        return UsageSnapshot(
            usedPercent: 14,
            products: [
                ProductUsage(key: "imagine", name: "Imagine", percent: 6),
                ProductUsage(key: "grok-bot", name: "Grok Bot", percent: 4),
                ProductUsage(key: "build", name: "Build", percent: 2),
                ProductUsage(key: "chat", name: "Chat", percent: 2)
            ],
            resetsAt: reset,
            planName: "Premium",
            prepaidCents: 800,
            onDemandUsedCents: 4,
            onDemandCapCents: 100,
            fetchedAt: now,
            isSample: true,
            isSignedIn: false,
            statusMessage: "Sample data. Sign in for your live usage."
        )
    }
}
