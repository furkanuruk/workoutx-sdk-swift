import Foundation

/// Access to `/v1/gifs/*` (API-key auth).
public struct GifsResource {
    let http: HTTPClient

    /// Fetch an exercise GIF as raw bytes. Accepts "0001" or "0001.gif".
    /// Free plan receives a watermarked variant; paid plans get the original.
    public func get(_ filename: String) async throws -> Data {
        let name = filename.lowercased().hasSuffix(".gif") ? filename : "\(filename).gif"
        return try await http.requestData("/v1/gifs/\(encodePath(name))")
    }

    /// Build a direct GIF URL (no request). Useful for image views.
    public static func url(_ filename: String, baseURL: String, apiKey: String?) -> String {
        let name = filename.lowercased().hasSuffix(".gif") ? filename : "\(filename).gif"
        var u = "\(baseURL)/v1/gifs/\(encodePath(name))"
        if let apiKey = apiKey,
           let enc = apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            u += "?api-key=\(enc)"
        }
        return u
    }
}
