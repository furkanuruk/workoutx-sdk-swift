import Foundation

public let kDefaultBaseURL = "https://api.workoutxapp.com"

/// Credentials for the Body Scan product.
public enum ScanAuth {
    /// A ready-to-use JWT from a prior login.
    case token(String)
    /// Credentials used to log in automatically on first scan call.
    case credentials(email: String, password: String)
}

/// Thread-safe token store that performs (and de-dupes) the login request.
actor TokenStore {
    private var cached: String?
    private let auth: ScanAuth?
    private let login: (String, String) async throws -> String

    init(auth: ScanAuth?, login: @escaping (String, String) async throws -> String) {
        self.auth = auth
        self.login = login
        if case let .token(t)? = auth { self.cached = t }
    }

    func set(_ token: String) { cached = token }

    func token() async throws -> String? {
        if let cached = cached { return cached }
        guard case let .credentials(email, password)? = auth else { return nil }
        let t = try await login(email, password)
        cached = t
        return t
    }
}

/// One client for both products (exercises + body scan).
///
/// ```swift
/// let wx = WorkoutX(apiKey: "wx_...", scan: .token("eyJ..."))
/// let lunges = try await wx.exercises.byName("lunges")
/// let credits = try await wx.scan.credits()
/// ```
public final class WorkoutX {
    public let exercises: ExercisesResource
    public let gifs: GifsResource
    public let workout: WorkoutResource
    public let supplements: SupplementsResource
    public let scan: ScanResource
    public let auth: AuthResource
    public let billing: BillingResource

    private let baseURL: String
    private let apiKey: String?
    private let tokens: TokenStore

    public init(
        apiKey: String? = nil,
        scan: ScanAuth? = nil,
        baseURL: String = kDefaultBaseURL,
        timeout: TimeInterval = 30,
        maxRetries: Int = 2,
        headers: [String: String] = [:],
        session: URLSession = .shared
    ) {
        let base = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        self.baseURL = base
        self.apiKey = apiKey

        var defaultHeaders = ["User-Agent": "workoutx-sdk-swift/0.1.0"]
        for (k, v) in headers { defaultHeaders[k] = v }

        // `http` is captured by the login closure below, so build it first.
        var httpRef: HTTPClient!
        let store = TokenStore(auth: scan) { email, password in
            struct LoginResponse: Decodable { let token: String }
            let res: LoginResponse = try await httpRef.request(
                "/v1/auth/login", method: "POST",
                body: ["email": email, "password": password])
            return res.token
        }
        self.tokens = store

        let http = HTTPClient(
            baseURL: base,
            apiKey: apiKey,
            bearerProvider: { try await store.token() },
            timeout: timeout,
            maxRetries: maxRetries,
            defaultHeaders: defaultHeaders,
            session: session)
        httpRef = http

        self.exercises = ExercisesResource(http: http)
        self.gifs = GifsResource(http: http)
        self.workout = WorkoutResource(http: http)
        self.supplements = SupplementsResource(http: http)
        self.scan = ScanResource(http: http)
        // A successful auth.login() caches the token (via the shared TokenStore)
        // so scan / billing work without re-supplying credentials.
        self.auth = AuthResource(http: http, onLogin: { token in await store.set(token) })
        self.billing = BillingResource(http: http)
    }

    /// Build a direct GIF URL with the API key in the query string.
    public func gifURL(_ filename: String) -> String {
        GifsResource.url(filename, baseURL: baseURL, apiKey: apiKey)
    }

    /// Manually set/replace the body-scan Bearer token.
    public func setScanToken(_ token: String) async {
        await tokens.set(token)
    }
}
