import Foundation

struct ProductUsage: Codable, Hashable, Identifiable {
    var id: String { key }
    var key: String
    var name: String
    var percent: Double
}

struct UsageSnapshot: Codable, Hashable {
    var usedPercent: Double
    var products: [ProductUsage]
    var resetsAt: Date?
    var planName: String?
    var prepaidCents: Int
    var fetchedAt: Date
    var isSample: Bool
    var isSignedIn: Bool
    var statusMessage: String?

    var grokBotPercent: Double? {
        products.first(where: { $0.key == "grok-bot" })?.percent
    }

    static let signedOut = UsageSnapshot(
        usedPercent: 0,
        products: [],
        resetsAt: nil,
        planName: nil,
        prepaidCents: 0,
        fetchedAt: .distantPast,
        isSample: false,
        isSignedIn: false,
        statusMessage: "Sign in to see live usage."
    )
}

enum UsageFormat {
    static func wholePercent(_ value: Double) -> Int {
        Int(value.rounded())
    }

    static func resetLabel(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "Reset time unavailable" }
        if date <= now { return "Resetting now" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEE, MMMM d 'at' h:mm a"
        return "Resets \(formatter.string(from: date))"
    }

    static func shortResetLabel(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "Reset unavailable" }
        if date <= now { return "Resetting now" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM d, h:mm a"
        return "Resets \(formatter.string(from: date))"
    }

    static func dollars(cents: Int) -> String {
        let value = Double(cents) / 100
        return value.formatted(.currency(code: "USD"))
    }
}
