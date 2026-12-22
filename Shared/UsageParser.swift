import Foundation

enum UsageParser {
    static func snapshot(from data: Data, fetchedAt: Date = Date()) throws -> UsageSnapshot {
        let root = try JSONSerialization.jsonObject(with: data)
        guard let object = root as? [String: Any] else {
            throw UsageClientError.invalidResponse
        }
        let config = (object["config"] as? [String: Any]) ?? object
        guard let used = double(config["creditUsagePercent"]) else {
            throw UsageClientError.missingUsage
        }

        let products = parseProducts(config["productUsage"])
        let period = config["currentPeriod"] as? [String: Any]
        let resetsAt = parseDate(period?["end"]) ?? parseDate(config["billingPeriodEnd"])
        let plan = string(object["subscriptionTier"]) ?? string(config["subscriptionTier"])
        let prepaid = cents(config["prepaidBalance"])
        let additional = config["additionalUsageLimit"] as? [String: Any]
        let onDemandUsed = optionalCents(additional?["spent"]) ?? optionalCents(config["onDemandUsed"])
        let onDemandCap = optionalCents(additional?["limit"]) ?? optionalCents(config["onDemandCap"])

        return UsageSnapshot(
            usedPercent: used,
            products: products,
            resetsAt: resetsAt,
            planName: plan,
            prepaidCents: prepaid,
            onDemandUsedCents: onDemandUsed,
            onDemandCapCents: onDemandCap,
            fetchedAt: fetchedAt,
            isSample: false,
            isSignedIn: true,
            statusMessage: nil
        )
    }

    private static func parseProducts(_ raw: Any?) -> [ProductUsage] {
        guard let rows = raw as? [[String: Any]] else { return [] }
        var products: [ProductUsage] = []
        for row in rows {
            guard let percent = double(row["usagePercent"]), percent > 0 else { continue }
            let identity = productIdentity(row["product"])
            products.append(ProductUsage(key: identity.key, name: identity.name, percent: percent))
        }
        return products.sorted { lhs, rhs in
            if lhs.percent == rhs.percent { return lhs.name < rhs.name }
            return lhs.percent > rhs.percent
        }
    }

    private static func productIdentity(_ raw: Any?) -> (key: String, name: String) {
        if let number = raw as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return identity(forNumericID: number.intValue)
        }
        let text = string(raw) ?? ""
        let normalized = text
            .lowercased()
            .replacingOccurrences(of: "product_", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
        switch normalized {
        case "grokbot", "bot":
            return ("grok-bot", "Grok Bot")
        case "grokbuild", "build":
            return ("build", "Build")
        case "grokchat", "chat":
            return ("chat", "Chat")
        case "imagine", "grokimagine", "image", "video":
            return ("imagine", "Imagine")
        case "voice":
            return ("voice", "Voice")
        case "api":
            return ("api", "API")
        case "appbuilder":
            return ("app-builder", "App Builder")
        case "automation", "automations":
            return ("automation", "Automation")
        case "cursor":
            return ("cursor", "Cursor")
        default:
            let name = text.isEmpty ? "Other" : prettify(text)
            return (normalized.isEmpty ? "other" : normalized, name)
        }
    }

    /// Numeric product ids seen on the credits config when the name is omitted.
    private static func identity(forNumericID id: Int) -> (key: String, name: String) {
        switch id {
        case 2: return ("build", "Build")
        case 4: return ("chat", "Chat")
        case 7: return ("app-builder", "App Builder")
        case 8: return ("automation", "Automation")
        default: return ("product-\(id)", "Product \(id)")
        }
    }

    private static func prettify(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "PRODUCT_", with: "")
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { part in
                let word = String(part)
                if word.uppercased() == word, word.count <= 3 { return word }
                return word.prefix(1).uppercased() + word.dropFirst().lowercased()
            }
            .joined(separator: " ")
    }

    private static func cents(_ raw: Any?) -> Int {
        optionalCents(raw) ?? 0
    }

    private static func optionalCents(_ raw: Any?) -> Int? {
        guard let raw else { return nil }
        if let object = raw as? [String: Any] {
            if object.isEmpty { return 0 }
            return int(object["val"])
        }
        return int(raw)
    }

    private static func parseDate(_ raw: Any?) -> Date? {
        guard let text = string(raw), !text.isEmpty else { return nil }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFraction.date(from: text) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: text)
    }

    private static func double(_ raw: Any?) -> Double? {
        if let number = raw as? NSNumber { return number.doubleValue }
        if let text = raw as? String { return Double(text) }
        return nil
    }

    private static func int(_ raw: Any?) -> Int? {
        if let number = raw as? NSNumber { return number.intValue }
        if let text = raw as? String { return Int(text) }
        return nil
    }

    private static func string(_ raw: Any?) -> String? {
        if let text = raw as? String { return text }
        if let number = raw as? NSNumber { return number.stringValue }
        return nil
    }
}
