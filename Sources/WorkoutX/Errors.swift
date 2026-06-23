import Foundation

/// Raised for any non-2xx response from the WorkoutX API.
public struct WorkoutXError: Error, CustomStringConvertible {
    public let status: Int
    public let path: String
    public let message: String
    public let code: String?
    public let tip: String?
    public let docs: String?
    /// Raw response body bytes (useful for debugging non-JSON errors).
    public let body: Data?

    public var isRateLimited: Bool { status == 429 }
    public var isAuthError: Bool { status == 401 || status == 403 }
    public var isNotFound: Bool { status == 404 }

    public var description: String { "WorkoutXError(\(status)): \(message)" }
}

/// Raised when a transport/network failure prevents getting a response.
public struct WorkoutXConnectionError: Error, CustomStringConvertible {
    public let underlying: Error
    public var description: String { "WorkoutXConnectionError: \(underlying)" }
}
