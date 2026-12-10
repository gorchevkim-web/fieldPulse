# FieldPulse

Field-sales app for store check-ins, today's visits and monthly incentives.
Flutter app for **Android 8+ and iOS 15+**, in **English and Arabic** (right-to-left). Check-ins are saved on the phone first and sent later, so the app works offline.

| Doc | What is inside |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Folder structure, offline sync design, choices we rejected |
| [RELEASE.md](RELEASE.md) | Branching, versioning, signing, store rollout, halting a rollout, hotfix |
| [NEXT.md](NEXT.md) | What was skipped, known weaknesses, next week |
| [docs/REQUIREMENTS_CHECKLIST.md](docs/REQUIREMENTS_CHECKLIST.md) | Every line of the brief → where it is done |
| [docs/STEP_BY_STEP_GUIDE.md](docs/STEP_BY_STEP_GUIDE.md) | Beginner guide: install, run, demo script |

---

## 1. What you need (all free)

| Tool | Version | Check |
|---|---|---|
| Flutter | 3.47 (stable) | `flutter --version` |
| Java (JDK) | 17 | `java -version` |
| Android SDK + a phone (USB debugging) or emulator | API 26+ | `adb devices` |
| Node.js (for the mock API, via `npx`) | 18+ | `node -v` |
| Xcode (iOS only, needs a Mac) | 16+ | `xcodebuild -version` |

No Docker, no paid accounts, nothing installed globally.

```bash
flutter pub get
```

## 2. Run the mock API

```bash
./scripts/mock-api.sh
# = npx @stoplight/prism-cli mock -h 0.0.0.0 mock-api/fieldpulse-mock-api.yaml
# -> http://localhost:4010
```

Try it: `curl http://localhost:4010/app-config`

Login with any email and a password of at least 6 characters (e.g. `rep@fieldpulse.test` / `secret123`).

> As agreed with the client, the OpenAPI spec `mock-api/fieldpulse-mock-api.yaml` and the mock API were designed
> and written as part of this project, from the brief. All endpoint mapping lives in
> `lib/data/api/fieldpulse_api.dart` and the `fromJson` methods in `lib/domain/models/`, so a change to the
> contract touches only those places.

## 3. Run each environment

| Env | Command | App id | App name | API |
|---|---|---|---|---|
| dev | `./scripts/run.sh dev` | `com.fieldpulse.app.dev` | FieldPulse Dev | local mock |
| staging | `./scripts/run.sh staging` | `com.fieldpulse.app.staging` | FieldPulse Staging | local mock (demo) |
| prod | `./scripts/run.sh prod` | `com.fieldpulse.app` | FieldPulse | `https://api.fieldpulse.example` |

All three can be **installed side by side** on one phone (different app ids).
API URLs live in `config/<env>.json`. `run.sh` runs `adb reverse tcp:4010 tcp:4010` so the phone (USB) or
emulator reaches the laptop's mock at `http://localhost:4010`.

Installable APKs for testers:

```bash
./scripts/build.sh dev            # build/app/outputs/flutter-apk/app-dev-debug.apk
./scripts/build.sh staging release
```

iOS (Mac): `flutter run --flavor dev --dart-define-from-file=config/dev.json` (schemes `dev`, `staging`, `prod`).

**Demo tip:** the mock stores are in Dubai. In dev/staging with **Real GPS** (the default), the app places them
around the phone's location the first time the list loads, keeping their distances from each other, so the
200 m rule works with real GPS anywhere (on an emulator, move the location in *Extended controls → Location*).
**Settings → Move demo stores to my location** places them again. **Settings → Demo location** can also
pretend to be *at the store* or *550 m away*. None of this exists in prod builds.

## 4. Tests and lint (same as CI)

```bash
./scripts/ci-local.sh     # format check, flutter analyze, all tests, dev build
flutter test              # unit + UI + screenshot tests only
flutter test test/unit/sync_queue_test.dart   # offline queue / no duplicates
flutter test test/unit/geofence_test.dart     # 200 m rule
```

On-device end-to-end test (mock API running):

```bash
adb reverse tcp:4010 tcp:4010
flutter test integration_test --flavor dev --dart-define-from-file=config/dev.json
```

## 5. Production release build (one command)

```bash
./scripts/create-keystore.sh   # once: creates the upload key outside the repo + android/key.properties (git-ignored)
./scripts/build-release.sh     # lint + tests + signed, R8-minified, obfuscated prod App Bundle + release notes
```

Output in `dist/<version>-<code>/`: `app-prod-release.aab`, `mapping.txt`, `debug-symbols.zip`,
`release-notes.txt`, `SHA256SUMS`. With `SENTRY_AUTH_TOKEN` set, symbols and the R8 mapping are uploaded to Sentry.

Store upload (configured, needs a Play account): `cd android && bundle exec fastlane deploy rollout:0.1`
(10% staged rollout). iOS: `cd ios && bundle exec fastlane release` (phased release). See [RELEASE.md](RELEASE.md).

## 6. Demo: forced update and kill switch

With the app open on the phone:

```bash
./scripts/mock-config.sh kill-switch    # incentives flag OFF  -> Incentives tab disappears
./scripts/mock-config.sh force-update   # minSupportedVersion 99.0.0 -> "Update required" screen
./scripts/mock-config.sh normal         # back to normal
```

The app re-reads `/app-config` whenever it comes back to the foreground (switch apps and back), and at every start.

## 7. Crash reporting

Sentry (free tier). Put the project DSN in `config/<env>.json` → `SENTRY_DSN`. Empty DSN = off (local dev).
Events logged: `checkin_success`, `checkin_failure`, `sync_delay` (see `lib/core/monitoring/telemetry.dart`).
