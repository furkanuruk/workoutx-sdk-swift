# WorkoutX Swift SDK — Fitness & Exercise API for Swift / iOS

[![Swift Package Manager](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20macOS%20%7C%20watchOS%20%7C%20tvOS-blue.svg)](https://github.com/furkanuruk/workoutx-sdk-swift)
[![license](https://img.shields.io/github/license/furkanuruk/workoutx-sdk-swift.svg)](./LICENSE)

The official Swift package for the [**WorkoutX API**](https://workoutxapp.com) —
1,300+ exercises with form GIFs, a workout generator, supplement intelligence, and AI
body-scan analysis, all behind one simple key. A modern Swift
[ExerciseDB alternative](https://workoutxapp.com/exercisedb-alternative.html) for fitness apps.

> 🔑 **[Get a free API key](https://workoutxapp.com/dashboard.html)** · 🌐 **[workoutxapp.com](https://workoutxapp.com)** · 📚 **[API docs](https://workoutxapp.com/docs.html)**

Covers exercises, GIFs, workout generator, supplements, Body Scan, account, and billing.
Native async/await, built on `URLSession`. iOS 13+ / macOS 10.15+ / watchOS 6+ / tvOS 13+.

## Install (Swift Package Manager)

```swift
dependencies: [
    .package(url: "https://github.com/furkanuruk/workoutx-sdk-swift", from: "0.1.0")
]
```

Then add `"WorkoutX"` to your target's dependencies.

## Quick start

```swift
import WorkoutX

let wx = WorkoutX(apiKey: "wx_your_key_here", scan: .token("eyJ..."))

// Exercises
let page    = try await wx.exercises.list(limit: 20)
let byId    = try await wx.exercises.get("0001")
let lunges  = try await wx.exercises.byName("lunges")
let similar = try await wx.exercises.similar("0001")
let alts    = try await wx.exercises.alternatives("0001", equipment: "dumbbell")

// GIFs
let data = try await wx.gifs.get("0001")   // Data
let src  = wx.gifURL("0001")               // String URL for AsyncImage

// Workout & supplements (dynamic JSON)
let workout = try await wx.workout.generate(["goal": "hypertrophy", "days": 4])
let stack   = try await wx.supplements.stack(["goal": "cut"])

// Body Scan
let credits = try await wx.scan.credits()
let history = try await wx.scan.history(limit: 10)

// Account & billing
let login    = try await wx.auth.login("u@x.com", "•••") // token cached for scan/auth/billing
let me       = try await wx.auth.me()
let keys     = try await wx.auth.listKeys()
let sub      = try await wx.billing.status()
let checkout = try await wx.billing.checkout(planId: "pro", billingCycle: "yearly") // -> { url }
```

## Authentication

| Product | Resources | Credential |
|---------|-----------|------------|
| Exercises | `exercises`, `gifs`, `workout`, `supplements` | `apiKey` (`wx_...`) |
| Body Scan / Account / Billing | `scan.*`, `auth.*`, `billing.*` | Bearer JWT |

```swift
WorkoutX(apiKey: key, scan: .token("eyJ..."))                          // ready token
WorkoutX(apiKey: key, scan: .credentials(email: "u@x.com", password: "•")) // auto-login
```

`auth`, `scan`, and `billing` share the same Bearer token — a successful
`auth.login()` caches it, so later `scan.*` / `billing.*` calls work without
re-supplying credentials. Google OAuth (`/v1/auth/google`) is a browser-redirect
flow and is intentionally not wrapped.

## Avoiding the "name as ID" 404

`exercises.get(id)` needs an exact numeric ID. For names use `byName`, or the
resolver that tries an ID then falls back to a name search:

```swift
let ex = try await wx.exercises.find("lunges")   // Exercise?
```

## Dynamic JSON

Flexible endpoints (workouts, supplements, scan) return a `JSON` enum with
ergonomic accessors:

```swift
let stack = try await wx.supplements.stack(["goal": "cut"])
let firstName = stack["items"]?[0]?["name"]?.stringValue
```

## Error handling

```swift
do {
    _ = try await wx.exercises.get("nope")
} catch let e as WorkoutXError {
    e.status      // 404
    e.code        // "Not Found"
    e.tip         // hint from API, when present
    e.isNotFound  // plus isAuthError, isRateLimited
}
```

Transient failures (429, 5xx, network) are retried automatically with backoff,
honoring `Retry-After`.

## About WorkoutX

[WorkoutX](https://workoutxapp.com) is a developer-first **fitness API** — a modern
**ExerciseDB alternative** that bundles everything you need to build workout, training,
and health apps behind a single key:

- 🏋️ **1,300+ exercises** with animated form **GIFs**, target & secondary muscles, equipment, and step-by-step instructions
- 🧠 **Workout generator** and multi-week training **programs**
- 💊 **Supplement intelligence** — recommended stacks per goal and per exercise
- 📸 **AI Body Scan** — body-fat %, measurements, and composition from photos
- 🔌 Clean REST API with **official SDKs** for JavaScript, Python, Flutter, and Swift

### Links

- 🌐 Website — https://workoutxapp.com
- 🔑 Get a free API key — https://workoutxapp.com/dashboard.html
- 📚 API documentation — https://workoutxapp.com/docs.html
- 🆚 ExerciseDB alternative — https://workoutxapp.com/exercisedb-alternative.html

### Official SDKs

- **JavaScript / TypeScript** — [`@workoutx/sdk`](https://www.npmjs.com/package/@workoutx/sdk) (npm)
- **Python** — [`workoutx-sdk`](https://pypi.org/project/workoutx-sdk/) (PyPI)
- **Flutter / Dart** — [`workoutx_sdk`](https://pub.dev/packages/workoutx_sdk) (pub.dev)
- **Swift** — [workoutx-sdk-swift](https://github.com/furkanuruk/workoutx-sdk-swift) (Swift Package Manager)

## License

MIT
