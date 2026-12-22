import Foundation

struct DeviceLogin: Equatable {
    var deviceCode: String
    var userCode: String
    var verificationURL: URL
    var interval: TimeInterval
    var expiresAt: Date
}

enum XAIAuth {
    static let clientID = "b1a00492-073a-47ea-816f-4c329264a828"
    static let scope = "openid profile email offline_access grok-cli:access api:access"
    static let deviceCodeURL = URL(string: "https://auth.x.ai/oauth2/device/code")!
    static let tokenURL = URL(string: "https://auth.x.ai/oauth2/token")!

    static func startDeviceLogin() async throws -> DeviceLogin {
        var request = URLRequest(url: deviceCodeURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = form([
            "client_id": clientID,
            "scope": scope
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status),
              let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let deviceCode = object["device_code"] as? String,
              let userCode = object["user_code"] as? String else {
            throw UsageClientError.auth("Could not start xAI sign-in.")
        }
        let complete = object["verification_uri_complete"] as? String
        let plain = object["verification_uri"] as? String
        guard let url = allowedVerificationURL(complete) ?? allowedVerificationURL(plain) else {
            throw UsageClientError.auth("xAI returned an unexpected sign-in address.")
        }
        let expires = (object["expires_in"] as? NSNumber)?.doubleValue ?? 1800
        let interval = max((object["interval"] as? NSNumber)?.doubleValue ?? 5, 5)
        return DeviceLogin(
            deviceCode: deviceCode,
            userCode: userCode,
            verificationURL: url,
            interval: interval,
            expiresAt: Date().addingTimeInterval(expires)
        )
    }

    static func waitForDeviceLogin(_ login: DeviceLogin) async throws -> AuthTokens {
        var interval = login.interval
        while Date() < login.expiresAt {
            try Task.checkCancellation()
            var request = URLRequest(url: tokenURL)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.httpBody = form([
                "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
                "client_id": clientID,
                "device_code": login.deviceCode
            ])
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            if (200..<300).contains(status) {
                return try tokens(from: object, previousRefresh: nil)
            }
            let error = object?["error"] as? String
            switch error {
            case "authorization_pending":
                try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            case "slow_down":
                interval += 5
                try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            case "access_denied", "authorization_denied":
                throw UsageClientError.auth("Sign-in was denied.")
            case "expired_token":
                throw UsageClientError.auth("The sign-in code expired. Start again.")
            default:
                let detail = (object?["error_description"] as? String) ?? error ?? "Sign-in failed."
                throw UsageClientError.auth(detail)
            }
        }
        throw UsageClientError.auth("The sign-in code expired. Start again.")
    }

    static func refresh(refreshToken: String, previous: AuthTokens) async throws -> AuthTokens {
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = form([
            "grant_type": "refresh_token",
            "client_id": clientID,
            "refresh_token": refreshToken
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard (200..<300).contains(status) else {
            throw UsageClientError.signedOut
        }
        return try tokens(from: object, previousRefresh: previous.refreshToken, previousUserID: previous.userID)
    }

    private static func tokens(
        from object: [String: Any]?,
        previousRefresh: String?,
        previousUserID: String? = nil
    ) throws -> AuthTokens {
        guard let object, let access = object["access_token"] as? String, !access.isEmpty else {
            throw UsageClientError.auth("xAI did not return an access token.")
        }
        let expiresIn = (object["expires_in"] as? NSNumber)?.doubleValue ?? 3600
        let refresh = (object["refresh_token"] as? String) ?? previousRefresh
        let userID = jwtSubject(access) ?? previousUserID
        return AuthTokens(
            accessToken: access,
            refreshToken: refresh,
            expiresAt: Date().addingTimeInterval(expiresIn),
            userID: userID
        )
    }

    private static func allowedVerificationURL(_ raw: String?) -> URL? {
        guard let raw, let url = URL(string: raw), url.scheme == "https",
              let host = url.host?.lowercased(),
              host == "x.ai" || host.hasSuffix(".x.ai") else {
            return nil
        }
        return url
    }

    private static func jwtSubject(_ token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        var payload = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let pad = (4 - payload.count % 4) % 4
        payload.append(String(repeating: "=", count: pad))
        guard let data = Data(base64Encoded: payload),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return object["sub"] as? String
    }

    private static func form(_ fields: [String: String]) -> Data {
        let allowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+="))
        let body = fields.map { key, value in
            let encodedKey = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let encodedValue = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(encodedKey)=\(encodedValue)"
        }
        .joined(separator: "&")
        return Data(body.utf8)
    }
}
