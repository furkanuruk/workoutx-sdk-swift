import XCTest
@testable import WorkoutX

final class WorkoutXTests: XCTestCase {
    // ── URL builders (no network) ───────────────────────────────────────────
    func testGifURL() {
        let wx = WorkoutX(apiKey: "wx_test")
        XCTAssertEqual(wx.gifURL("0001"), "https://api.workoutxapp.com/v1/gifs/0001.gif?api-key=wx_test")
    }

    func testGifURLNormalizesExtension() {
        let wx = WorkoutX(apiKey: "wx_test")
        XCTAssertTrue(wx.gifURL("0001.gif").contains("/0001.gif"))
    }

    // ── exercises ───────────────────────────────────────────────────────────
    func testListSendsKeyAndPagination() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { _ in
            .json(["total": 1, "count": 1, "data": [["id": "0001", "name": "Sit-up"]]])
        }
        _ = try await wx.exercises.list(limit: 20, offset: 40)
        let req = MockURLProtocol.last
        XCTAssertEqual(req.path, "/v1/exercises")
        XCTAssertEqual(req.query, ["limit": "20", "offset": "40"])
        XCTAssertEqual(req.headers["x-workoutx-key"], "wx_test")
        XCTAssertNil(req.headers["authorization"])
    }

    func testByNameRoute() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { _ in
            .json([["id": "0007", "name": "lunges"]])
        }
        let res = try await wx.exercises.byName("lunges", limit: 1)
        XCTAssertEqual(res.first?.name, "lunges")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/exercises/name/lunges")
        XCTAssertEqual(MockURLProtocol.last.query, ["limit": "1"])
    }

    func testStructuredError() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { _ in
            .json(["error": "Not Found", "message": "no such", "tip": "use byName"], status: 404)
        }
        do {
            _ = try await wx.exercises.get("bad")
            XCTFail("expected error")
        } catch let e as WorkoutXError {
            XCTAssertEqual(e.status, 404)
            XCTAssertEqual(e.code, "Not Found")
            XCTAssertEqual(e.message, "no such")
            XCTAssertEqual(e.tip, "use byName")
            XCTAssertTrue(e.isNotFound)
        }
    }

    func testFindFallsBackToNameOn404() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { req in
            if req.path == "/v1/exercises/lunges" {
                return .json(["error": "Not Found"], status: 404)
            }
            return .json([["id": "0007", "name": "lunges"]])
        }
        let ex = try await wx.exercises.find("lunges")
        XCTAssertEqual(ex?.id, "0007")
        XCTAssertEqual(MockURLProtocol.requests.count, 2)
    }

    // ── gifs ────────────────────────────────────────────────────────────────
    func testGifGetRawBytes() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { _ in .raw("GIF89a") }
        let data = try await wx.gifs.get("0001")
        XCTAssertEqual(String(decoding: data, as: UTF8.self), "GIF89a")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/gifs/0001.gif")
    }

    // ── auth ────────────────────────────────────────────────────────────────
    func testRegisterPostsBody() async throws {
        let wx = WorkoutX.mocked { _ in .json(["requiresVerification": true], status: 201) }
        _ = try await wx.auth.register(email: "a@b.com", password: "supersecret", name: "A")
        let req = MockURLProtocol.last
        XCTAssertEqual(req.method, "POST")
        XCTAssertEqual(req.path, "/v1/auth/register")
        XCTAssertEqual(req.json?["email"] as? String, "a@b.com")
        XCTAssertEqual(req.json?["name"] as? String, "A")
    }

    func testLoginCachesTokenForBearerCalls() async throws {
        let wx = WorkoutX.mocked { req in
            if req.path == "/v1/auth/login" {
                return .json(["token": "jwt-123", "user": ["id": "u1"], "apiKeys": []])
            }
            return .json(["id": "u1"])
        }
        let res = try await wx.auth.login("a@b.com", "pw")
        XCTAssertEqual(res["token"]?.stringValue, "jwt-123")

        _ = try await wx.auth.me()
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/auth/me")
        XCTAssertEqual(MockURLProtocol.last.headers["authorization"], "Bearer jwt-123")
        XCTAssertEqual(MockURLProtocol.requests.filter { $0.path == "/v1/auth/login" }.count, 1)
    }

    func testKeyCrudVerbs() async throws {
        let wx = WorkoutX.mocked(scan: .token("t")) { _ in .json([:]) }
        _ = try await wx.auth.createKey(name: "CI key")
        XCTAssertEqual(MockURLProtocol.last.method, "POST")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/auth/keys")

        _ = try await wx.auth.deleteKey("key_42")
        XCTAssertEqual(MockURLProtocol.last.method, "DELETE")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/auth/keys/key_42")

        _ = try await wx.auth.updateKeyPlan("key_42", planId: "pro")
        XCTAssertEqual(MockURLProtocol.last.method, "PATCH")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/auth/keys/key_42/plan")
        XCTAssertEqual(MockURLProtocol.last.json?["planId"] as? String, "pro")
    }

    func testVerifyEmailQueryParamPublic() async throws {
        let wx = WorkoutX.mocked { _ in .json(["verified": true]) }
        _ = try await wx.auth.verifyEmail("tok-abc")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/auth/verify-email")
        XCTAssertEqual(MockURLProtocol.last.query, ["token": "tok-abc"])
        XCTAssertNil(MockURLProtocol.last.headers["authorization"])
    }

    func testBearerWithoutCredentialsThrowsBeforeRequest() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test") { _ in .json([:]) }
        do {
            _ = try await wx.auth.me()
            XCTFail("expected 401")
        } catch let e as WorkoutXError {
            XCTAssertEqual(e.status, 401)
        }
        XCTAssertTrue(MockURLProtocol.requests.isEmpty)
    }

    // ── billing ─────────────────────────────────────────────────────────────
    func testCheckoutPostsPlanAndCycle() async throws {
        let wx = WorkoutX.mocked(scan: .token("jwt")) { _ in
            .json(["url": "https://checkout.stripe.com/abc"])
        }
        let out = try await wx.billing.checkout(planId: "pro", billingCycle: "yearly")
        XCTAssertEqual(out["url"]?.stringValue, "https://checkout.stripe.com/abc")
        let req = MockURLProtocol.last
        XCTAssertEqual(req.method, "POST")
        XCTAssertEqual(req.path, "/v1/billing/checkout")
        XCTAssertEqual(req.json?["planId"] as? String, "pro")
        XCTAssertEqual(req.json?["billingCycle"] as? String, "yearly")
        XCTAssertEqual(req.headers["authorization"], "Bearer jwt")
    }

    func testCheckoutDefaultsMonthly() async throws {
        let wx = WorkoutX.mocked(scan: .token("jwt")) { _ in .json(["url": "x"]) }
        _ = try await wx.billing.checkout(planId: "basic")
        XCTAssertEqual(MockURLProtocol.last.json?["billingCycle"] as? String, "monthly")
    }

    func testPortalPostsNoBody() async throws {
        let wx = WorkoutX.mocked(scan: .token("jwt")) { _ in .json(["url": "p"]) }
        _ = try await wx.billing.portal()
        XCTAssertEqual(MockURLProtocol.last.method, "POST")
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/billing/portal")
        XCTAssertNil(MockURLProtocol.last.body)
    }

    // ── http behaviour ──────────────────────────────────────────────────────
    func testScanAutoLoginThenCache() async throws {
        let wx = WorkoutX.mocked(scan: .credentials(email: "a@b.com", password: "pw")) { req in
            if req.path == "/v1/auth/login" {
                return .json(["token": "tok-1", "user": [:], "apiKeys": []])
            }
            return .json(["credits": 5])
        }
        let credits = try await wx.scan.credits()
        XCTAssertEqual(credits["credits"]?.intValue, 5)
        XCTAssertEqual(MockURLProtocol.requests.first?.path, "/v1/auth/login")
        XCTAssertEqual(MockURLProtocol.last.headers["authorization"], "Bearer tok-1")

        _ = try await wx.scan.me()
        XCTAssertEqual(MockURLProtocol.requests.filter { $0.path == "/v1/auth/login" }.count, 1)
    }

    func testScanPacksIsPublic() async throws {
        let wx = WorkoutX.mocked { _ in .json(["packs": []]) }
        _ = try await wx.scan.packs()
        XCTAssertEqual(MockURLProtocol.last.path, "/v1/scan/packs")
        XCTAssertNil(MockURLProtocol.last.headers["authorization"])
        XCTAssertNil(MockURLProtocol.last.headers["x-workoutx-key"])
    }

    func testRetryOn503ThenSuccess() async throws {
        // requests.count includes the in-flight request (appended before reply),
        // so the 1st attempt sees count==1 (→503) and the 2nd sees count==2 (→ok).
        let wx = WorkoutX.mocked(apiKey: "wx_test", maxRetries: 2) { _ in
            MockURLProtocol.requests.count < 2
                ? .json(["error": "busy"], status: 503)
                : .json(["total": 0, "count": 0, "data": []])
        }
        _ = try await wx.exercises.list()
        XCTAssertEqual(MockURLProtocol.requests.count, 2)
    }

    func testCustomHeadersMerged() async throws {
        let wx = WorkoutX.mocked(apiKey: "wx_test", headers: ["X-Trace": "abc"]) { _ in
            .json(["total": 0, "count": 0, "data": []])
        }
        _ = try await wx.exercises.list()
        XCTAssertEqual(MockURLProtocol.last.headers["x-trace"], "abc")
        XCTAssertTrue((MockURLProtocol.last.headers["user-agent"] ?? "").contains("workoutx-sdk-swift"))
    }
}
