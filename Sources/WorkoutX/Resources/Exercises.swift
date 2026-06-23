import Foundation

/// Access to `/v1/exercises/*` (API-key auth).
public struct ExercisesResource {
    let http: HTTPClient

    public func list(limit: Int? = nil, offset: Int? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises", query: ["limit": limit, "offset": offset])
    }

    /// Look up a single exercise by exact numeric ID (e.g. "0001").
    /// IDs are not sequential — use ``byName(_:limit:offset:)`` or ``find(_:)`` for names.
    public func get(_ id: String) async throws -> Exercise {
        try await http.request("/v1/exercises/\(encodePath(id))")
    }

    public func byName(_ name: String, limit: Int? = nil, offset: Int? = nil) async throws -> [Exercise] {
        try await http.request("/v1/exercises/name/\(encodePath(name))", query: ["limit": limit, "offset": offset])
    }

    public func byBodyPart(_ bodyPart: String, limit: Int? = nil, offset: Int? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/bodyPart/\(encodePath(bodyPart))", query: ["limit": limit, "offset": offset])
    }

    public func byTarget(_ target: String, limit: Int? = nil, offset: Int? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/target/\(encodePath(target))", query: ["limit": limit, "offset": offset])
    }

    public func byEquipment(_ equipment: String, limit: Int? = nil, offset: Int? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/equipment/\(encodePath(equipment))", query: ["limit": limit, "offset": offset])
    }

    /// Multi-filter search (plan-gated: requires the `multiFilter` feature).
    public func search(_ query: [String: Any?] = [:]) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/search", query: query)
    }

    public func similar(_ id: String, limit: Int? = nil, offset: Int? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/\(encodePath(id))/similar", query: ["limit": limit, "offset": offset])
    }

    public func alternatives(_ id: String, equipment: String? = nil, excludeEquipment: String? = nil) async throws -> Paginated<Exercise> {
        try await http.request("/v1/exercises/\(encodePath(id))/alternatives",
                               query: ["equipment": equipment, "excludeEquipment": excludeEquipment])
    }

    public func calories(_ id: String, query: [String: Any?] = [:]) async throws -> JSON {
        try await http.request("/v1/exercises/\(encodePath(id))/calories", query: query)
    }

    public func bodyPartList() async throws -> [String] { try await http.request("/v1/exercises/bodyPartList") }
    public func targetList() async throws -> [String] { try await http.request("/v1/exercises/targetList") }
    public func equipmentList() async throws -> [String] { try await http.request("/v1/exercises/equipmentList") }
    public func secondaryMuscleList() async throws -> [String] { try await http.request("/v1/exercises/secondaryMuscleList") }

    /// Try an ID first; on 404 fall back to a name search. Returns nil if neither matches.
    public func find(_ idOrName: String) async throws -> Exercise? {
        do {
            return try await get(idOrName)
        } catch let e as WorkoutXError where e.isNotFound {
            return try await byName(idOrName, limit: 1).first
        }
    }
}
