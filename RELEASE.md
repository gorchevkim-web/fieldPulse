# Release management

How a FieldPulse change goes from a laptop to 400 reps, and what we do when it goes wrong.

## 1. Branching (trunk-based)

```
main ──●──●──●──●────●──●──▶   always releasable, protected (PR + green CI required)
        \   /  ↑ tag v1.3.0     \
  feature/x    release             hotfix/1.3.1 (from tag v1.3.0) ──● tag v1.3.1 ──▶ merged back to main
```

* Work happens on short-lived `feature/…` branches → pull request → **CI must pass** (lint, tests, builds of
  all 3 flavours) → review → squash or merge into `main`.
* A release is **a tag on main**: `git tag v1.3.0 && git push origin v1.3.0` → the `Release` workflow builds the signed
  bundle, uploads symbols, and sends it to Play at 10% (behind a manual approval: GitHub "production" environment).
* Unfinished features are merged behind a **feature flag** (off in `/app-config`) instead of long-lived branches.

## 2. Versioning

| | Rule | Example |
|---|---|---|
| Version name (users see it) | Semantic versioning `MAJOR.MINOR.PATCH` from the git tag (CI) or `pubspec.yaml` (local). MAJOR = breaking/backend contract change, MINOR = features, PATCH = fixes/hotfixes | `1.3.1` |
| Version code (Android) / build number (iOS) | **Set by `scripts/version.sh`, never by hand**: minutes since 2024-01-01 UTC | `1545017` |
| Flavour suffix | dev `-dev`, staging `-stg` (Android `versionNameSuffix`) | `1.3.1-stg` |

Why minutes-since-epoch for the code: it always increases (stores reject a lower code), it is unique per build
without a counter file or server, hotfix branches can't collide with main, and it fits Android's 2.1-billion limit.
The same number is the iOS `CFBundleVersion` and the Sentry `dist`, so a crash maps to an exact build.

## 3. Signing

**Secrets are never committed.** `.gitignore` blocks `*.jks`, `*.keystore`, `*.p12`, `*.p8`, `key.properties`, `.env`.
The Gradle build reads signing values from **environment variables** (CI) or **`android/key.properties`** (laptop,
git-ignored), see `android/app/build.gradle.kts`. A prod release without the real key **fails on purpose**
instead of silently using the debug key.

### Android

* Upload keystore on the laptop: `./scripts/create-keystore.sh` → `~/.fieldpulse-keys/upload-keystore.jks`
  (outside the repo) + `android/key.properties`. Backed up in the team password manager.
* In CI: keystore as base64 secret `FP_UPLOAD_KEYSTORE_BASE64` + passwords as secrets.
* **Play App Signing:** Google keeps the real *app signing key* in its own secure storage and signs the APKs users
  download. We only sign uploads with our *upload key*. Benefits: the key that users trust cannot be leaked from
  our laptops, Google can produce optimised APKs from our App Bundle, and the upload key can be replaced.
* **If the upload key is lost (or leaked):** users are not affected. The account owner opens Play Console →
  *Test and release → App integrity → App signing → Request upload key reset*, creates a new key
  (`create-keystore.sh`), exports its certificate (`keytool -export -rfc …`) and uploads it. Google registers the
  new key (usually within a few days). Until then we cannot upload new versions, so hotfixes wait; that's why the key
  is backed up. *Without* Play App Signing a lost key would mean the app can never be updated again (new package
  name, all reps reinstall).

### iOS (configured, needs a paid Apple Developer account to run)

* `ios/fastlane/Matchfile`: **fastlane match** stores the *Apple Distribution certificate* and *App Store
  provisioning profiles* for `com.fieldpulse.app(.staging/.dev)` **encrypted** in a private git repo
  (`FP_MATCH_GIT_URL`, password `MATCH_PASSWORD`). CI and every developer run `fastlane certificates`
  (read-only) and get the same signing identity. Only an admin runs `fastlane certificates_admin`.
* App Store Connect API key (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`) as CI secrets: no 2FA prompts.
* The Xcode project has schemes `dev`, `staging`, `prod` and configurations `Debug/Release/Profile-<env>`
  with their own bundle ids. `fastlane build` sets manual signing on `Release-prod` with the match profile.
* **When the distribution certificate expires (after 1 year):** apps already on the App Store and in users'
  hands keep working. We simply can't sign *new* builds, and profiles that use it become invalid. Fix: admin runs
  `fastlane match nuke distribution` (revokes the old one) then `fastlane certificates_admin` (creates a new
  certificate and profiles, re-encrypts them in the repo); CI picks them up on the next run. We put a calendar
  reminder 30 days before expiry. Provisioning profiles also expire yearly and are renewed the same way.

## 4. How a release reaches users

1. Merge to `main` (CI green). QA installs **staging** (`FieldPulse Staging`, side by side with prod).
2. Tag `vX.Y.Z` → `Release` workflow (or locally `./scripts/build-release.sh`):
   lint + tests → signed, R8-minified, obfuscated AAB → release notes from commits → R8 mapping + Dart symbols to Sentry.
3. **Android – Play Console:** `fastlane deploy rollout:0.1` uploads to the **production track at 10%**
   (`release_status: inProgress`). Optionally `fastlane internal` first for an internal test track.
4. **Watch for 24–48 h:** Sentry crash-free users ≥ 99.5% for the new release, `checkin_failure` rate,
   `sync_delay` p95, Play vitals (ANRs), rep feedback.
5. Widen: `fastlane rollout to:0.5` → `fastlane rollout to:1.0`.
6. **iOS – App Store Connect:** `fastlane beta` → TestFlight for QA, then `fastlane release` submits with
   **phased release** (Apple: 1% → 2% → 5% → 10% → 20% → 50% → 100% over 7 days; can be paused up to 30 days total).
7. After full rollout, raise `minSupportedVersion` in `/app-config` only when an old version must stop being used
   (e.g. an API change).

## 5. When a release in the store is bad

**Stores can't roll back.** Users who updated keep the bad version until a newer one arrives. So the plan is:
limit the blast radius, switch off the problem remotely, then ship a fix with a higher version code.

| Step | Android | iOS |
|---|---|---|
| 1. Stop it spreading (minutes) | `fastlane halt` (or Play Console → *Halt rollout*). New users stop getting it | App Store Connect → *Pause phased release* (automatic updates stop) |
| 2. Switch off the broken feature for everyone | set its flag to `false` in `/app-config` (kill switch); the app hides it on next start/resume | same |
| 3. Protect data | check-ins are queued locally; nothing is lost while a feature is off or the server rejects | same |
| 4. Ship the fix | hotfix (below), roll out 10% → 100% faster after checks | expedited review request, then phased or full release |
| 5. Force old versions off (if needed) | raise `minSupportedVersion` → the bad version shows *Update required* | same |
| 6. If the old version was good and only a resume is needed | `fastlane resume` | resume phased release |

Communicate: tell field supervisors on WhatsApp/email what reps will see; payroll if check-ins were affected
(Sentry `checkin_failure` + server data show who/when). Afterwards: a short blameless post-mortem and a test for it.

## 6. Hotfix

```bash
git checkout -b hotfix/1.3.1 v1.3.0      # start from what is in the store, not from main
# fix + test (+ a test that would have caught it)
# open a PR to the hotfix branch -> CI must pass
git tag v1.3.1 && git push origin v1.3.1  # Release workflow builds and uploads (10%)
git checkout main && git merge hotfix/1.3.1   # bring the fix back to main
```

The version code is time-based, so the hotfix is always higher than the bad build. For a critical issue, widen the
rollout quickly (10% for 1–2 hours with no new crashes → 100%).

## 7. Environments and change management

| | dev | staging | prod |
|---|---|---|---|
| App id | `com.fieldpulse.app.dev` | `com.fieldpulse.app.staging` | `com.fieldpulse.app` |
| API | local mock | staging API (demo: local mock) | production API (HTTPS only) |
| Who | developers | QA, product, pilot reps | 400 reps |
| Demo location switch | yes | yes | **no** |
| Sentry environment | dev | staging | prod |

* Every change goes through a PR with CI; `main` is protected.
* Risky features ship **dark** behind a flag, are turned on for staging first, then prod.
* Backend contract changes are backwards compatible for at least the previous app version still in the field.

## 8. Monitoring

* **Sentry** (free tier) receives crashes (Dart, Android, iOS) with readable traces:
  R8 `mapping.txt` (`sentry-cli upload-proguard`), Dart symbols for `--obfuscate` (`sentry_dart_plugin`), iOS dSYM
  (`sentry_debug_files_upload`). Release = `fieldpulse@<name>+<code>` → crash-free rate per release.
* Events: `checkin_success`, `checkin_failure` (with reason: tooFar, mockedLocation, alreadyCheckedIn,
  locationOff, permissionDenied, gpsTimeout, rejected_by_server), `sync_delay` (seconds between check-in and
  server confirmation).
* Alerts to set: crash-free users < 99.5% for the latest release; `checkin_failure` spike; `sync_delay` > 1 h.
