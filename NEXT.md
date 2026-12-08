# What's next

## Skipped / not possible in this setup

* **Official mock API spec** was not supplied. `mock-api/fieldpulse-mock-api.yaml` was written from the brief.
  When the official file arrives: replace it, compare field names, adjust `fieldpulse_api.dart` and the
  `fromJson` methods (all API mapping is in those places).
* **Store upload** (Fastlane `supply` / `pilot` / `deliver`) is written and configured, but can't run without
  Google Play and Apple developer accounts.
* **iOS signing** is configured (match, schemes, Fastfile) but not executed: no paid Apple account, and this was built
  on Linux. The iOS build (unsigned) is covered by the CI `build-ios` job on a macOS runner.
* **Sentry DSN / auth token** are empty in `config/*.json`: create a free Sentry project and fill them in.
* **Baseline profiles** are an Android-native (Jetpack Macrobenchmark) feature that doesn't apply to Flutter's
  Dart code. Instead, start-up is kept fast by design (local-only first frame) and measured with
  `scripts/measure-startup.sh`. No real mid-range device numbers recorded yet.
* **Play Integrity / App Attest**: not done (certificate pinning was done instead, as the "nice to have").

## Known weaknesses

* Mock API is static: it always returns the same stores/incentives, and the duplicate-key behaviour lives in the
  spec description, not in a running server.
* Background sync timing on iOS is decided by the OS (BGTaskScheduler may run late or rarely). Foreground,
  resume and connectivity triggers cover most cases.
* `checkedInAt` is the phone's clock. A rep could change the time. The server should compare it with
  `serverReceivedAt` and flag large differences.
* Fake-GPS detection uses `isMocked` only. Rooted devices can bypass it.
* The 10-minute same-store duplicate window is a client rule. The server must enforce the business rule too.
* Accessibility was tested with automated checks (200% text, tap targets, labels), not yet with real TalkBack /
  VoiceOver users.
* Screenshot tests use Flutter's test font (boxes). They check layout/RTL, not real glyph rendering.
* Token refresh is not implemented: when the token expires the rep logs in again (queued check-ins are kept).

## With another week

1. Run against the official spec; contract tests in CI (Prism validation proxy against the spec).
2. Real device testing on a low/mid Android 8 phone: cold start numbers, battery, offline in the field.
3. Refresh tokens + silent re-login; encrypt the SQLite DB (SQLCipher) for lost/stolen phones.
4. Play Integrity / App Attest token on check-in so the server can trust the device.
5. Sentry alerts + a small dashboard (crash-free per release, check-in failure reasons, sync delay p95).
6. Real-font screenshot tests (load Noto Sans Arabic in tests) and manual TalkBack/VoiceOver pass.
7. Server-side duplicate rule and clock-skew detection; show "accepted by payroll" status from the server.
8. Map view of nearby stores and directions.
9. Firebase App Distribution (free) for staging builds to QA.
10. Run the iOS release lane end to end on a Mac with a paid account.
