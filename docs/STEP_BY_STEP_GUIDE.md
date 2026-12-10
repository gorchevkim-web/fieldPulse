# FieldPulse – Step-by-step guide

A simple guide for running, testing and presenting FieldPulse.
No experience with this project needed. Follow the steps in order.

---

## Part A – One-time setup (about 30 minutes)

### A1. Install the free tools

| Tool | Why | How to check it works |
|---|---|---|
| **Flutter** (stable) | builds the app | `flutter --version` |
| **Android Studio** (includes Android SDK) | Android tools + emulator | `adb --version` |
| **Java 17** | Android build | `java -version` |
| **Node.js 18+** | runs the mock server | `node -v` |
| **Git** | code history | `git --version` |

Then run `flutter doctor` and fix anything with a red ✗ for Android.
(Accept Android licences with `flutter doctor --android-licenses`.)

### A2. Get the code

```bash
git clone <repository-url> fieldpulse
cd fieldpulse
flutter pub get
```

### A3. Connect a phone (or start an emulator)

* **Phone:** Settings → About phone → tap *Build number* 7 times → Developer options → turn on **USB debugging** → connect USB → allow the prompt.
* **Emulator:** Android Studio → Device Manager → create a Pixel device → ▶.

Check: `adb devices` shows one device.

---

## Part B – Run the app (every time)

### B1. Start the mock server (Terminal 1, keep it open)

```bash
./scripts/mock-api.sh
```

You should see `Prism is listening on http://0.0.0.0:4010`.
This is a fake backend that answers like the real one.

### B2. Start the app (Terminal 2)

```bash
./scripts/run.sh dev
```

First time takes a few minutes. The app called **FieldPulse Dev** opens on the phone.

### B3. Log in

* Email: `rep@fieldpulse.test`
* Password: `secret123` (any 6+ characters work with the mock)

---

## Part C – What each screen does

| Tab | What you see | What to try |
|---|---|---|
| **Stores** | Nearby stores, distance, *Check in* button | Tap *Check in* |
| **Today** | Today's check-ins and their sync status | *Sync now*, *Retry* |
| **Incentives** | Monthly progress (134 of 220 check-ins), money earned | Pull down to refresh |
| **Settings** | Language, demo location, version, sign out | Switch to العربية |

### Sync status labels

| Label | Meaning |
|---|---|
| Waiting to send | saved on the phone, not sent yet |
| Sending… | being sent now |
| Sent | the server has it (payroll will count it) |
| Not sent, will retry | no internet / server problem, retries automatically |
| Rejected by server | server refused it, will not retry |

---

## Part D – Demo script (about 10 minutes)

Do these in order in front of the reviewer.

**1. Login and secure session.** Log in. Close the app fully, open it again: still logged in (token is in the
Android Keystore / iOS Keychain, not in plain files).

**2. The 200 m rule.**
Settings → *Demo location* → **Pretend I am 550 m away** → Stores → *Check in*
→ red message: "You are 556 m from the store. Check-in is allowed within 200 m."
Settings → **Pretend I am at the store** → *Check in* → "Checked in and sent".
(With *Real GPS* the demo stores are placed around your location; this switch exists only in dev/staging builds.)

**3. Offline queue, no duplicates.**
Turn on **Airplane mode** → check in at another store → "Saved on phone…".
Today tab → status **Not sent, will retry**, counter "1 check-in not sent yet".
Turn Airplane mode **off** → it changes to **Sent** by itself (or tap *Sync now*).
Explain: each check-in has a unique key, the same key is used on retry, so the server never counts it twice.

**4. Double tap protection.** Tap *Check in* twice on the same store → "You already checked in at this store…".

**5. Arabic + right-to-left.** Settings → العربية → everything flips to right-to-left, store names in Arabic.

**6. Kill switch (Terminal 3).**
```bash
./scripts/mock-config.sh kill-switch
```
Switch to another app and back → the **Incentives** tab disappears.

**7. Forced update.**
```bash
./scripts/mock-config.sh force-update
```
Switch apps and back → **Update required** screen, cannot be skipped.
```bash
./scripts/mock-config.sh normal
```
Switch apps and back → normal again.

**8. Three environments side by side.**
```bash
./scripts/build.sh staging
adb install -r build/app/outputs/flutter-apk/app-staging-debug.apk
```
Phone now has *FieldPulse Dev* and *FieldPulse Staging* (and prod) installed together.

**9. Tests and CI.**
```bash
./scripts/ci-local.sh
```
Show: format check, lint, 51 tests passing, build. Open `.github/workflows/ci.yml`: the same steps run on every
pull request on GitHub.

**10. One-command release.**
```bash
./scripts/create-keystore.sh     # only the first time
./scripts/build-release.sh
```
Show `dist/<version>-<code>/`: signed `app-prod-release.aab`, `mapping.txt`, `release-notes.txt`.
Open `android/fastlane/Fastfile`: `deploy` uploads at **10%** (`rollout: 0.1`), `halt` stops a bad release.

**11. Explain the release plan.** Use RELEASE.md: branching, versioning, signing, Play App Signing, what happens if
the key is lost, bad release → halt + kill switch + hotfix.

---

## Part E – Common problems

| Problem | Fix |
|---|---|
| App says "No internet" on login | Mock server not running (B1), or run `adb reverse tcp:4010 tcp:4010` |
| `adb: no devices` | Reconnect USB, accept the "Allow USB debugging" prompt |
| Check-in always rejected | Settings → Demo location → *Pretend I am at the store* |
| Location permission asked | Tap *Allow while using the app* (only used at check-in) |
| `build-release.sh`: "no upload key" | Run `./scripts/create-keystore.sh` first |
| Gradle build very slow first time | Normal (downloads); next builds are faster |
| Kill switch / update not showing | Bring the app to the background and back (it reloads config on resume) |

---

## Part F – Where things are in the code (for developers)

| I want to change… | File |
|---|---|
| API address per environment | `config/dev.json`, `config/staging.json`, `config/prod.json` |
| The 200 m distance | `lib/core/geo/geofence.dart` (`maxDistanceM`) |
| A text / translation | `lib/l10n/app_en.arb` and `app_ar.arb`, then `flutter gen-l10n` |
| An API call | `lib/data/api/fieldpulse_api.dart` |
| Offline sync rules | `lib/domain/sync/sync_engine.dart` |
| A screen | `lib/features/<screen>/` |
| Release steps | `scripts/build-release.sh`, `android/fastlane/Fastfile` |
