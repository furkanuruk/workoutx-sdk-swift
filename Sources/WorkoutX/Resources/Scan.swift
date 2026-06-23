import Foundation

/// Access to the Body Scan product (`/v1/scan/*`). Requires Bearer auth.
public struct ScanResource {
    let http: HTTPClient

    public func credits() async throws -> JSON {
        try await http.request("/v1/scan/credits", auth: .bearer)
    }

    public func me() async throws -> JSON {
        try await http.request("/v1/scan/me", auth: .bearer)
    }

    public func history(limit: Int? = nil, offset: Int? = nil) async throws -> JSON {
        try await http.request("/v1/scan/history", query: ["limit": limit, "offset": offset], auth: .bearer)
    }

    public func listKeys() async throws -> JSON {
        try await http.request("/v1/scan/keys", auth: .bearer)
    }

    public func createKey(name: String) async throws -> JSON {
        try await http.request("/v1/scan/keys", method: "POST", body: ["name": name], auth: .bearer)
    }

    public func deleteKey(_ id: String) async throws -> JSON {
        try await http.request("/v1/scan/keys/\(encodePath(id))", method: "DELETE", auth: .bearer)
    }

    public func checkout(_ body: [String: Any] = [:]) async throws -> JSON {
        try await http.request("/v1/scan/checkout", method: "POST", body: body, auth: .bearer)
    }

    /// Public list of credit packs (no auth required).
    public func packs() async throws -> JSON {
        try await http.request("/v1/scan/packs")
    }
}
