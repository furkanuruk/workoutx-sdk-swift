import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum AuthMode { case key, bearer }

/// Internal HTTP layer: builds requests, attaches auth, retries transient failures.
final class HTTPClient {
    let baseURL: String
    let apiKey: String?
    let bearerProvider: (() async throws -> String?)?
    let timeout: TimeInterval
    let maxRetries: Int
    let defaultHeaders: [String: String]
    let session: URLSession

    init(
        baseURL: String,
        apiKey: String?,
        bearerProvider: (() async throws -> String?)?,
        timeout: TimeInterval,
        maxRetries: Int,
        defaultHeaders: [String: String],
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.bearerProvider = bearerProvider
        self.timeout = timeout
        self.maxRetries = maxRetries
        self.defaultHeaders = defaultHeaders
        self.session = session
    }

    func requestData(
        _ path: String,
        method: String = "GET",
        query: [String: Any?] = [:],
        body: [String: Any]? = nil,
        auth: AuthMode = .key
    ) async throws -> Data {
        guard var components = URLComponents(string: baseURL + path) else {
            throw WorkoutXConnectionError(underlying: URLError(.badURL))
        }
        let items = query.compactMap { (k, v) -> URLQueryItem? in
            guard let v = v else { return nil }
            return URLQueryItem(name: k, value: String(describing: v))
        }
        if !items.isEmpty { components.queryItems = items }
        guard let url = components.url else {
            throw WorkoutXConnectionError(underlying: URLError(.badURL))
        }

        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = method
        for (k, v) in defaultHeaders { req.setValue(v, forHTTPHeaderField: k) }

        if let body = body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        switch auth {
        case .bearer:
            let token = try await bearerProvider?()
            guard let token = token, !token.isEmpty else {
                throw WorkoutXError(
                    status: 401, path: path,
                    message: "Body-scan endpoints require authentication. Provide a scan token or credentials.",
                    code: "Unauthorized", tip: nil, docs: nil, body: nil)
            }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        case .key:
            if let apiKey = apiKey { req.setValue(apiKey, forHTTPHeaderField: "X-WorkoutX-Key") }
        }

        var lastError: Error?
        for attempt in 0...maxRetries {
            do {
                let (data, response) = try await session.data(for: req)
                guard let http = response as? HTTPURLResponse else {
                    throw WorkoutXConnectionError(underlying: URLError(.badServerResponse))
                }
                if (http.statusCode == 429 || http.statusCode >= 500), attempt < maxRetries {
                    let retryAfter = Self.retryAfter(http) ?? Self.backoff(attempt)
                    try await Self.sleep(retryAfter)
                    continue
                }
                if !(200..<300).contains(http.statusCode) {
                    throw Self.toError(status: http.statusCode, path: path, data: data)
                }
                return data
            } catch let e as WorkoutXError {
                throw e
            } catch {
                lastError = error
                if attempt < maxRetries {
                    try await Self.sleep(Self.backoff(attempt))
                    continue
                }
                throw WorkoutXConnectionError(underlying: error)
            }
        }
        throw WorkoutXConnectionError(underlying: lastError ?? URLError(.unknown))
    }

    func request<T: Decodable>(
        _ path: String,
        method: String = "GET",
        query: [String: Any?] = [:],
        body: [String: Any]? = nil,
        auth: AuthMode = .key,
        as type: T.Type = T.self
    ) async throws -> T {
        let data = try await requestData(path, method: method, query: query, body: body, auth: auth)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw WorkoutXConnectionError(underlying: error)
        }
    }

    // ── helpers ────────────────────────────────────────────────────────────
    private static func retryAfter(_ http: HTTPURLResponse) -> TimeInterval? {
        guard let h = http.value(forHTTPHeaderField: "Retry-After"), let s = Double(h) else { return nil }
        return s
    }

    private static func backoff(_ attempt: Int) -> TimeInterval {
        min(2.0, 0.25 * pow(2.0, Double(attempt))) + Double.random(in: 0...0.1)
    }

    private static func sleep(_ seconds: TimeInterval) async throws {
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    private static func toError(status: Int, path: String, data: Data) -> WorkoutXError {
        var message = "HTTP \(status) for \(path)"
        var code: String?
        var tip: String?
        var docs: String?
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            code = obj["error"] as? String
            tip = obj["tip"] as? String
            docs = obj["docs"] as? String
            if let m = obj["message"] as? String { message = m }
            else if let e = obj["error"] as? String { message = e }
        }
        return WorkoutXError(status: status, path: path, message: message,
                             code: code, tip: tip, docs: docs, body: data)
    }
}

/// Percent-encode a path segment (e.g. an exercise name).
func encodePath(_ s: String) -> String {
    s.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? s
}
