# Requirements checklist

Every line of the brief, and where it is done. ✅ done · ⚙️ configured, needs a paid account to run · 📝 documented

## 1. What the app must do

| # | Requirement | Status | Where |
|---|---|---|---|
| 1 | Log in, keep the session securely on the device | ✅ | `features/auth/login_screen.dart`, `data/repositories/auth_repository.dart`, `core/storage/secure_session_store.dart` |
| 2 | Nearby stores | ✅ | `features/stores/`, `data/repositories/store_repository.dart` (sorted by distance, cached offline) |
| 2 | Check-in with GPS location and time | ✅ | `data/repositories/check_in_repository.dart` (lat, lng, accuracy, distance, UTC time) |
| 2 | Reject a check-in more than 200 m from the store | ✅ | `core/geo/geofence.dart` + message "You are N m from the store…" |
| 3 | Queue check-ins locally when offline | ✅ | `data/db/check_in_queue.dart` (SQLite, saved before any network call) |
| 3 | Sync later without duplicates | ✅ | `domain/sync/sync_engine.dart` (idempotency key, claim, backoff) |
| 3 | Show each check-in's sync status | ✅ | Today tab: Waiting / Sending / Sent / Not sent, will retry / Rejected + Retry button |
| 4 | Today's visits | ✅ | `features/visits/` |
| 4 | Incentive progress for the month | ✅ | `features/incentives/` (progress bar, achieved/target, earned, potential) |
| 5 | English and Arabic | ✅ | `lib/l10n/app_en.arb`, `app_ar.arb`, language switch on login + settings, Arabic store names |
| 5 | Right-to-left layout | ✅ | Flutter locale → RTL; `AlignmentDirectional`; test `Arabic: … right-to-left` + screenshots |
| 6 | Read app-config | ✅ | `data/repositories/config_repository.dart` (cache + refresh at start and on resume) |
| 6 | Force update when installed < minimum | ✅ | `features/config/force_update_screen.dart`, `core/version/version.dart` |
| 6 | Hide a feature when its flag is off | ✅ | `features/home_shell.dart` (`incentives`, `todayVisits` flags) |

## Quality targets

| Target | Status | Where |
|---|---|---|
| Crash-free ≥ 99.5% | ✅ | Sentry + readable traces + staged rollout + alert (RELEASE.md §8) |
| Cold start < 2 s mid-range | ✅ design / 📝 measure | Local-only first frame (`main.dart`, `AppViewModel.start`); `scripts/measure-startup.sh` |
| No continuous GPS | ✅ | `core/location/location_service.dart`: one fix at check-in, last-known for the list |
| Android 8 (API 26) / iOS 15 | ✅ | `minSdk = 26`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0` |
| TalkBack / VoiceOver, 200% font | ✅ | Semantics labels, live region, 48 dp targets, scrollable layouts; tests at 200% EN+AR + guideline tests |
| 10% first, then widen | ✅ ⚙️ | `android/fastlane/Fastfile` (`rollout: 0.1`, `rollout to:`), iOS `phased_release: true` |

## Must have: the app

| # | Requirement | Status | Where |
|---|---|---|---|
| 1 | All six features | ✅ | above |
| 2 | Clear architecture | ✅ | MVVM + repositories + domain, ARCHITECTURE.md |
| 2 | Local database | ✅ | SQLite (`data/db/app_database.dart`) |
| 2 | Background sync | ✅ | WorkManager / BGTaskScheduler (`data/sync/background_sync.dart`, `ios/Runner/AppDelegate.swift`) |
| 2 | Idempotency key per check-in, retries never duplicate | ✅ | `CheckIn.id` (UUID v4) = PK = `Idempotency-Key` header; tests |
| 3 | Token in Android Keystore / iOS Keychain | ✅ | `flutter_secure_storage` options in `secure_session_store.dart` |
| 4 | Unit tests: sync queue | ✅ | `test/unit/sync_queue_test.dart` (15 tests), `check_in_repository_test.dart` |
| 4 | Unit tests: distance check | ✅ | `test/unit/geofence_test.dart` |
| 4 | At least one UI test | ✅ | `test/widget/app_ui_test.dart` (10), `integration_test/app_test.dart` (on device) |

## Must have: production readiness

| # | Requirement | Status | Where |
|---|---|---|---|
| 5 | Dev, staging, prod builds | ✅ | Android `productFlavors`; iOS schemes `dev/staging/prod` + `Debug/Release/Profile-<env>` |
| 5 | Own API URL per env | ✅ | `config/dev.json`, `staging.json`, `prod.json` |
| 5 | Own app id / bundle id, side by side | ✅ | `com.fieldpulse.app(.dev/.staging)`, names "FieldPulse Dev/Staging" |
| 6 | CI config in the repo | ✅ | `.github/workflows/ci.yml` |
| 6 | Lint, unit tests and build on every PR | ✅ | jobs `test` (format + analyze + tests), `build-android` (3 flavours), `build-ios` |
| 6 | Real run or same steps locally | ✅ | `./scripts/ci-local.sh` (real GitHub run once the repo is pushed) |
| 7 | Signing secrets never committed | ✅ | `.gitignore`; Gradle reads env vars or `key.properties` |
| 7 | Android release keystore on laptop | ✅ | `scripts/create-keystore.sh` (`~/.fieldpulse-keys/`) |
| 7 | Explain Play App Signing + lost upload key | 📝 | RELEASE.md §3 |
| 7 | iOS distribution cert + profiles (match) | ⚙️ | `ios/fastlane/Matchfile`, `Fastfile` |
| 7 | Explain certificate expiry | 📝 | RELEASE.md §3 |
| 8 | Version code / build number automatic | ✅ | `scripts/version.sh` → `--build-number` |
| 8 | Explain version name scheme | 📝 | RELEASE.md §2 |
| 9 | One command → signed, R8-minified AAB with release notes | ✅ | `./scripts/build-release.sh` |
| 9 | Store upload written + staged rollout | ⚙️ | `android/fastlane/Fastfile` (`supply`, `rollout: 0.1`); iOS `pilot` / `deliver phased_release` |
| 10 | Crash reporting | ✅ | Sentry (`main.dart`) |
| 10 | R8 mapping / dSYM upload | ✅ ⚙️ | `build-release.sh` (`upload-proguard`, `sentry_dart_plugin`), iOS `sentry_debug_files_upload` |
| 10 | Events: check-in success, failure, sync delay | ✅ | `core/monitoring/telemetry.dart` |
| 11 | Forced update + kill switch live in demo | ✅ | `./scripts/mock-config.sh force-update / kill-switch / normal` |
| 11 | RELEASE.md: what to do when a release is bad | 📝 | RELEASE.md §5 |

## Nice to have

| Item | Status | Where |
|---|---|---|
| Release readiness for Android **and** iOS | ✅ Android / ⚙️ iOS | iOS: schemes, match, gym, pilot, deliver, dSYM |
| Real CI run on GitHub Actions | ⏳ | Runs automatically when the repo is pushed |
| Baseline profile / measured startup improvement | ✅ partial | Startup kept local-only + deferred background init; measurement script. See NEXT.md |
| Certificate pinning / Play Integrity / App Attest | ✅ pinning | `CERT_PINS` → `fieldpulse_api.dart` |
| Screenshot tests EN + AR | ✅ | `test/golden/` (6 screenshots) |

## What to send

| Deliverable | Status |
|---|---|
| Repository with full git history | ✅ (multiple commits, not squashed) |
| README.md | ✅ |
| ARCHITECTURE.md | ✅ |
| RELEASE.md | ✅ |
| NEXT.md | ✅ |
