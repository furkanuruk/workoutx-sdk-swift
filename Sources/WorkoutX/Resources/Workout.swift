import Foundation

/// Access to `/v1/workout/*` (API-key auth).
public struct WorkoutResource {
    let http: HTTPClient

    /// Generate a single workout (plan-gated: requires `workoutGenerator`).
    public func generate(_ query: [String: Any?] = [:]) async throws -> JSON {
        try await http.request("/v1/workout/generate", query: query)
    }

    /// Generate a multi-week program (plan-gated: requires `workoutPrograms`).
    public func program(_ query: [String: Any?] = [:]) async throws -> JSON {
        try await http.request("/v1/workout/program", query: query)
    }
}
