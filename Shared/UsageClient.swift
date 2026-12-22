import Foundation

enum UsageClientError: LocalizedError {
    case invalidResponse
    case missingUsage
    case signedOut
    case http(Int, String)
    case keychain(OSStatus)
    case auth(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Grok returned an unreadable usage response."
        case .missingUsage:
            return "Grok did not include a weekly usage percentage."
        case .signedOut:
            return "Sign in to read live usage."
        case .http(let status, let detail):
            return detail.isEmpty ? "Usage request failed (\(status))." : detail
        case .keychain:
            return "Could not save the sign-in on this iPhone."
        case .auth(let message):
            return message
        }
    }
}

enum UsageClient {
    static let billingURL = URL(string: "https://cli-chat-proxy.grok.com/v1/billing?format=credits")!
    static let userURL = URL(string: "https://cli-chat-proxy.grok.com/v1/user?include=subscription")!
    static let stableVersionURL = URL(string: "https://x.ai/cli/stable")!
    static let fallbackClientVersion = "1.0.116"

    static func fetchUsage() async throws -> UsageSnapshot {
        let tokens = try await freshTokens()
        var request = URLRequest(url: billingURL)
        request.timeoutInterval = 20
        let version = await clientVersion()
        request.setValue("Bearer \(tokens.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("xai-grok-cli", forHTTPHeaderField: "X-XAI-Token-Auth")
        request.setValue(version, forHTTPHeaderField: "x-grok-client-version")
        request.setValue("headless", forHTTPHeaderField: "x-grok-client-mode")
        request.setValue("grok-shell/\(version)", forHTTPHeaderField: "User-Agent")
        if let userID = tokens.userID, !userID.isEmpty {
            request.setValue(userID, forHTTPHeaderField: "x-userid")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 || status == 403 {
            throw UsageClientError.signedOut
        }
        guard (200..<300).contains(status) else {
            throw UsageClientError.http(status, serverMessage(data))
        }
        var snapshot = try UsageParser.snapshot(from: data)
        if let plan = await fetchPlanName(tokens: tokens, version: version) {
            snapshot.planName = plan
        }
        return snapshot
    }

    private static func fetchPlanName(tokens: AuthTokens, version: String) async -> String? {
        var request = URLRequest(url: userURL)
        request.timeoutInterval = 12
        request.setValue("Bearer \(tokens.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("xai-grok-cli", forHTTPHeaderField: "X-XAI-Token-Auth")
        request.setValue(version, forHTTPHeaderField: "x-grok-client-version")
        request.setValue("headless", forHTTPHeaderField: "x-grok-client-mode")
        if let userID = tokens.userID, !userID.isEmpty {
            request.setValue(userID, forHTTPHeaderField: "x-userid")
        }
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let status = (response as? HTTPURLResponse)?.statusCode,
              (200..<300).contains(status),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let raw = object["subscriptionTier"] as? String else {
            return nil
        }
        return UsageFormat.displayPlanName(raw)
    }

    static func freshTokens() async throws -> AuthTokens {
        guard var tokens = KeychainStore.load() else { throw UsageClientError.signedOut }
        if tokens.expiresAt.timeIntervalSinceNow > 120 {
            return tokens
        }
        guard let refresh = tokens.refreshToken, !refresh.isEmpty else {
            throw UsageClientError.signedOut
        }
        tokens = try await XAIAuth.refresh(refreshToken: refresh, previous: tokens)
        try KeychainStore.save(tokens)
        return tokens
    }

    private static func clientVersion() async -> String {
        var request = URLRequest(url: stableVersionURL)
        request.timeoutInterval = 8
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let status = (response as? HTTPURLResponse)?.statusCode,
              (200..<300).contains(status),
              let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              text.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression) != nil else {
            return fallbackClientVersion
        }
        return text
    }

    private static func serverMessage(_ data: Data) -> String {
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = object["error"] as? String {
            return error
        }
        return String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}

enum UsageRefresh {
    static func refresh() async -> UsageSnapshot {
        guard KeychainStore.isSignedIn else {
            let sample = SampleUsage.snapshot()
            return sample
        }
        do {
            let snapshot = try await UsageClient.fetchUsage()
            UsageStore.save(snapshot)
            return snapshot
        } catch {
            if var cached = UsageStore.load(), !cached.isSample {
                cached.statusMessage = error.localizedDescription
                return cached
            }
            return UsageSnapshot(
                usedPercent: 0,
                products: [],
                resetsAt: nil,
                planName: nil,
                prepaidCents: 0,
                onDemandUsedCents: nil,
                onDemandCapCents: nil,
                fetchedAt: Date(),
                isSample: false,
                isSignedIn: true,
                statusMessage: error.localizedDescription
            )
        }
    }
}
