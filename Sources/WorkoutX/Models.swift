import Foundation

/// A single exercise record. Extra/plan-gated fields are available via `extra`.
public struct Exercise: Decodable {
    public let id: String
    public let name: String
    public let bodyPart: String
    public let equipment: String
    public let target: String
    public let secondaryMuscles: [String]
    public let instructions: [String]
    public let gifUrl: String?

    private enum CodingKeys: String, CodingKey {
        case id, name, bodyPart, equipment, target, secondaryMuscles, instructions, gifUrl
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // id and name are always present; the rest may be omitted on some
        // endpoints/plans, so default them rather than failing to decode.
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        bodyPart = try c.decodeIfPresent(String.self, forKey: .bodyPart) ?? ""
        equipment = try c.decodeIfPresent(String.self, forKey: .equipment) ?? ""
        target = try c.decodeIfPresent(String.self, forKey: .target) ?? ""
        secondaryMuscles = try c.decodeIfPresent([String].self, forKey: .secondaryMuscles) ?? []
        instructions = try c.decodeIfPresent([String].self, forKey: .instructions) ?? []
        gifUrl = try c.decodeIfPresent(String.self, forKey: .gifUrl)
    }
}

/// Standard paginated list envelope (`total`, `count`, `data`).
public struct Paginated<T: Decodable>: Decodable {
    public let total: Int
    public let count: Int
    public let data: [T]
}
