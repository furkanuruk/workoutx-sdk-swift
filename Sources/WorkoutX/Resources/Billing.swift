import Foundation

/// Subscription billing (`/v1/billing/*`). Requires Bearer auth.
///
/// `POST /v1/billing/webhook` (Stripe's server-to-server callback) is
/// intentionally not wrapped — it requires the raw request body and
/// Stripe-Signature header from an actual HTTP server, not a client SDK call.
public struct BillingResource {
    let http: HTTPClient

    /// Current subscription status, plan, and renewal date.
    public func status() async throws -> JSON {
        try await http.request("/v1/billing/status", auth: .bearer)
    }

    /// Create a Stripe Checkout session. `planId` is basic/pro/ultra.
    ///
    /// Returns `{ "url": ... }` — redirect the user there to complete payment.
    public func checkout(planId: String, billingCycle: String = "monthly") async throws -> JSON {
        try await http.request(
            "/v1/billing/checkout", method: "POST",
            body: ["planId": planId, "billingCycle": billingCycle], auth: .bearer)
    }

    /// Open the Stripe Customer Portal (manage/cancel subscription).
    public func portal() async throws -> JSON {
        try await http.request("/v1/billing/portal", method: "POST", auth: .bearer)
    }
}
