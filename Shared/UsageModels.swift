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
    var onDemandUsedCents: Int? = nil
    var onDemandCapCents: Int? = nil
    var fetchedAt: Date
    var isSample: Bool
    var isSignedIn: Bool
    var statusMessage: String?

    var grokBotPercent: Double? {
        products.first(where: { $0.key == "grok-bot" })?.percent
    }

    /// Product slices ordered by weekly usage, largest first.
    var productsByUsage: [ProductUsage] {
        products.sorted { lhs, rhs in
            if lhs.percent == rhs.percent { return lhs.name < rhs.name }
            return lhs.percent > rhs.percent
        }
    }

    static let signedOut = UsageSnapshot(
        usedPercent: 0,
        products: [],
        resetsAt: nil,
        planName: nil,
        prepaidCents: 0,
        onDemandUsedCents: nil,
        onDemandCapCents: nil,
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

    static func shortResetLabel(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "Reset unavailable" }
        if date <= now { return "Resetting now" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM d, h:mm a"
        return "Resets \(formatter.string(from: date))"
    }

    static func weekdayResetLabel(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "Reset unavailable" }
        if date <= now { return "Resetting now" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEE 'at' h:mm a"
        return "Resets \(formatter.string(from: date))"
    }

    static func dollars(cents: Int) -> String {
        let value = Double(cents) / 100
        return value.formatted(.currency(code: "USD"))
    }

    static func displayPlanName(_ raw: String?) -> String {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let key = trimmed
            .lowercased()
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        switch key {
        case "", "grokpro", "premium", "xpremium", "xbasic":
            return "Premium"
        case "xpremiumplus":
            return "Premium+"
        case "supergrok", "supergrokpro":
            return "SuperGrok"
        case "supergrokheavy":
            return "SuperGrok Heavy"
        case "supergroklite":
            return "SuperGrok Lite"
        default:
            return trimmed
        }
    }
}
