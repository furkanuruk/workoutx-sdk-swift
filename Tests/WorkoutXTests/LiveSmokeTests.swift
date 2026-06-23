import XCTest
@testable import WorkoutX

/// Live smoke tests against the real API. Gated behind WX_LIVE=1 so normal
/// `swift test` runs stay offline/deterministic.
final class LiveSmokeTests: XCTestCase {
    var live: Bool { ProcessInfo.processInfo.environment["WX_LIVE"] == "1" }

    func testPublicPacks() async throws {
        try XCTSkipUnless(live, "set WX_LIVE=1 to run live tests")
        let wx = WorkoutX()
        let packs = try await wx.scan.packs()
        XCTAssertNotNil(packs["packs"], "expected a 'packs' key")
    }

    func testProtectedWithoutKeyThrows() async throws {
        try XCTSkipUnless(live, "set WX_LIVE=1 to run live tests")
        let wx = WorkoutX()
        do {
            _ = try await wx.exercises.list()
            XCTFail("expected an auth error")
        } catch let e as WorkoutXError {
            XCTAssertTrue(e.isAuthError, "status=\(e.status)")
        }
    }
}
