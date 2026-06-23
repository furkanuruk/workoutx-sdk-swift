import Foundation

/// Account, API-key, and webhook management (`/v1/auth/*`).
///
/// `register`, `login`, `forgotPassword`, `resetPassword`, `verifyEmail` and
/// `resendVerification` are public — no token needed. Everything else requires
/// the Bearer token returned by `login`.
///
/// Google OAuth (`/v1/auth/google`) is a browser-redirect flow and is not
/// wrapped here — it only makes sense from a web app, not an SDK call.
public struct AuthResource {
    let http: HTTPClient
    /// Called with the token after a successful `login`, so `scan` / `billing`
    /// work without re-supplying credentials.
    let onLogin: ((String) async -> Void)?

    init(http: HTTPClient, onLogin: ((String) async -> Void)? = nil) {
        self.http = http
        self.onLogin = onLogin
    }

    /// Create a new account. Sends a verification email; no token issued yet.
    public func register(email: String, password: String, name: String? = nil) async throws -> JSON {
        var body: [String: Any] = ["email": email, "password": password]
        if let name = name { body["name"] = name }
        return try await http.request("/v1/auth/register", method: "POST", body: body)
    }

    /// Log in and receive a Bearer token (also used by `scan` / `billing`).
    @discardableResult
    public func login(_ email: String, _ password: String) async throws -> JSON {
        let json: JSON = try await http.request(
            "/v1/auth/login", method: "POST", body: ["email": email, "password": password])
        if let token = json["token"]?.stringValue, let onLogin = onLogin {
            await onLogin(token)
        }
        return json
    }

    /// Get the current user's profile.
    public func me() async throws -> JSON {
        try await http.request("/v1/auth/me", auth: .bearer)
    }

    /// Update the current user's display name.
    public func updateMe(name: String) async throws -> JSON {
        try await http.request("/v1/auth/me", method: "PATCH", body: ["name": name], auth: .bearer)
    }

    /// Change the current user's password.
    public func changePassword(currentPassword: String, newPassword: String) async throws -> JSON {
        try await http.request(
            "/v1/auth/change-password", method: "POST",
            body: ["currentPassword": currentPassword, "newPassword": newPassword], auth: .bearer)
    }

    /// List the current user's API keys.
    public func listKeys() async throws -> JSON {
        try await http.request("/v1/auth/keys", auth: .bearer)
    }

    /// Create a new API key.
    public func createKey(name: String? = nil) async throws -> JSON {
        var body: [String: Any] = [:]
        if let name = name { body["name"] = name }
        return try await http.request("/v1/auth/keys", method: "POST", body: body, auth: .bearer)
    }

    /// Delete an API key by ID.
    public func deleteKey(_ id: String) async throws -> JSON {
        try await http.request("/v1/auth/keys/\(encodePath(id))", method: "DELETE", auth: .bearer)
    }

    /// Change the plan assigned to an API key.
    public func updateKeyPlan(_ id: String, planId: String) async throws -> JSON {
        try await http.request(
            "/v1/auth/keys/\(encodePath(id))/plan", method: "PATCH",
            body: ["planId": planId], auth: .bearer)
    }

    /// Usage statistics for the current user (optionally for one API key).
    public func usage(days: Int? = nil, apiKey: String? = nil) async throws -> JSON {
        try await http.request("/v1/auth/usage", query: ["days": days, "apiKey": apiKey], auth: .bearer)
    }

    /// Request a password-reset email. Always succeeds (no email enumeration).
    public func forgotPassword(_ email: String) async throws -> JSON {
        try await http.request("/v1/auth/forgot-password", method: "POST", body: ["email": email])
    }

    /// Complete a password reset using the token from `forgotPassword`.
    public func resetPassword(token: String, password: String) async throws -> JSON {
        try await http.request(
            "/v1/auth/reset-password", method: "POST", body: ["token": token, "password": password])
    }

    /// Verify an email address using the token from the verification email.
    public func verifyEmail(_ token: String) async throws -> JSON {
        try await http.request("/v1/auth/verify-email", query: ["token": token])
    }

    /// Resend the verification email. Always succeeds (no email enumeration).
    public func resendVerification(_ email: String) async throws -> JSON {
        try await http.request("/v1/auth/resend-verification", method: "POST", body: ["email": email])
    }

    /// Get the current user's registered webhook URL.
    public func getWebhook() async throws -> JSON {
        try await http.request("/v1/auth/webhook", auth: .bearer)
    }

    /// Set (or clear, with `nil`) the webhook URL.
    public func setWebhook(_ webhookURL: String?) async throws -> JSON {
        try await http.request(
            "/v1/auth/webhook", method: "PATCH",
            body: ["webhookUrl": webhookURL ?? NSNull()], auth: .bearer)
    }

    /// Send a test event to the registered webhook URL.
    public func testWebhook() async throws -> JSON {
        try await http.request("/v1/auth/webhook/test", method: "POST", auth: .bearer)
    }
}
