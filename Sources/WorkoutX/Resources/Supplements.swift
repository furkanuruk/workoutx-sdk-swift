import Foundation

/// Access to `/v1/supplements/*` (API-key auth).
public struct SupplementsResource {
    let http: HTTPClient

    public func list(_ query: [String: Any?] = [:]) async throws -> JSON {
        try await http.request("/v1/supplements", query: query)
    }

    public func filters() async throws -> JSON {
        try await http.request("/v1/supplements/filters")
    }

    /// Build a recommended stack (plan-gated: requires `supplementStacks`).
    public func stack(_ query: [String: Any?] = [:]) async throws -> JSON {
        try await http.request("/v1/supplements/stack", query: query)
    }

    public func forExercise(_ exerciseId: String) async throws -> JSON {
        try await http.request("/v1/supplements/exercise/\(encodePath(exerciseId))")
    }

    public func get(_ id: String) async throws -> JSON {
        try await http.request("/v1/supplements/\(encodePath(id))")
    }
}
