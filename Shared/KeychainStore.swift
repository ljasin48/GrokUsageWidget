import Foundation
import Security

struct AuthTokens: Codable {
    var accessToken: String
    var refreshToken: String?
    var expiresAt: Date
    var userID: String?
}

enum KeychainStore {
    private static let service = "com.ljasin.GrokUsage"
    private static let account = "xai.oauth"

    static func save(_ tokens: AuthTokens) throws {
        let data = try JSONEncoder().encode(tokens)
        var query = baseQuery()
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw UsageClientError.keychain(status)
        }
    }

    static func load() -> AuthTokens? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(AuthTokens.self, from: data)
    }

    static func clear() {
        SecItemDelete(baseQuery() as CFDictionary)
    }

    static var isSignedIn: Bool {
        load() != nil
    }

    private static func baseQuery() -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        if let group = accessGroup() {
            query[kSecAttrAccessGroup as String] = group
        }
        return query
    }

    /// Shared keychain group, prefixed with the team id from the default access group.
    private static func accessGroup() -> String? {
        guard let prefix = teamPrefix() else { return nil }
        return "\(prefix).com.ljasin.GrokUsage"
    }

    private static func teamPrefix() -> String? {
        let probeAccount = "team-prefix-probe"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: probeAccount,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true
        ]
        var item: CFTypeRef?
        var status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = Data("probe".utf8)
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            status = SecItemAdd(add as CFDictionary, &item)
            if status == errSecSuccess {
                status = SecItemCopyMatching(query as CFDictionary, &item)
            }
        }
        guard status == errSecSuccess,
              let attributes = item as? [String: Any],
              let group = attributes[kSecAttrAccessGroup as String] as? String,
              let prefix = group.split(separator: ".").first else {
            return nil
        }
        return String(prefix)
    }
}
