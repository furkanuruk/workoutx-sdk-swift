import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import WorkoutX

/// A `URLProtocol` that intercepts every request the SDK makes, records it,
/// and returns a canned reply — so unit tests run fully offline and can assert
/// on the exact request the SDK built (URL, method, headers, JSON body).
final class MockURLProtocol: URLProtocol {
    struct Captured {
        let url: URL
        let method: String
        let headers: [String: String]  // lowercased keys
        let body: Data?

        var path: String { url.path }
        var query: [String: String] {
            var out: [String: String] = [:]
            URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.forEach { out[$0.name] = $0.value ?? "" }
            return out
        }
        var json: [String: Any]? {
            guard let body = body else { return nil }
            return (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        }
    }

    struct Reply {
        var status: Int = 200
        var data: Data = Data()
        var headers: [String: String] = ["Content-Type": "application/json"]

        static func json(_ object: Any, status: Int = 200) -> Reply {
            Reply(status: status, data: try! JSONSerialization.data(withJSONObject: object))
        }
        static func raw(_ string: String, status: Int = 200) -> Reply {
            Reply(status: status, data: Data(string.utf8))
        }
    }

    // Static because URLSession instantiates the protocol itself.
    static var requests: [Captured] = []
    static var replyFor: ((Captured) -> Reply)!

    static func reset(_ reply: @escaping (Captured) -> Reply) {
        requests = []
        replyFor = reply
    }

    static var last: Captured { requests.last! }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let captured = Captured(
            url: request.url!,
            method: request.httpMethod ?? "GET",
            headers: Self.lowercasedHeaders(request.allHTTPHeaderFields ?? [:]),
            body: Self.bodyData(request))
        Self.requests.append(captured)

        let reply = Self.replyFor(captured)
        let response = HTTPURLResponse(
            url: request.url!, statusCode: reply.status,
            httpVersion: "HTTP/1.1", headerFields: reply.headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    // URLSession converts httpBody to a stream, so read whichever is present.
    private static func bodyData(_ request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let size = 4096
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: size)
        defer { buf.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buf, maxLength: size)
            if read <= 0 { break }
            data.append(buf, count: read)
        }
        return data.isEmpty ? nil : data
    }

    private static func lowercasedHeaders(_ h: [String: String]) -> [String: String] {
        var out: [String: String] = [:]
        for (k, v) in h { out[k.lowercased()] = v }
        return out
    }
}

extension WorkoutX {
    /// Build a client whose transport is the `MockURLProtocol`, with the given
    /// reply handler installed.
    static func mocked(
        apiKey: String? = nil,
        scan: ScanAuth? = nil,
        headers: [String: String] = [:],
        maxRetries: Int = 2,
        reply: @escaping (MockURLProtocol.Captured) -> MockURLProtocol.Reply
    ) -> WorkoutX {
        MockURLProtocol.reset(reply)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        return WorkoutX(
            apiKey: apiKey, scan: scan, maxRetries: maxRetries,
            headers: headers, session: session)
    }
}
