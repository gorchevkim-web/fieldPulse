# Architecture

## Pattern: MVVM with simple layers

```
UI (screens)  ──listens to──▶  ViewModel (ChangeNotifier)
                                   │ calls
                                   ▼
                              Repository  ──▶  API client (Dio)      ──▶ mock / real backend
                                   │       ──▶  SQLite (sqflite)     ──▶ offline queue + cache
                                   │       ──▶  Secure storage        ──▶ session token
                                   ▼
                              Domain: models, SyncEngine, 200 m rule (pure Dart, unit-tested)
```

* **Screens** only draw state and forward taps.
* **ViewModels** (`ChangeNotifier`, built into Flutter) hold screen state. Screens rebuild with `ListenableBuilder`.
* **Repositories** decide *where* data comes from: network first, local cache when offline.
* **Domain** has no Flutter UI code: models, the sync rules and the distance rule, all unit-tested.
* **AppServices** (`lib/app_services.dart`) creates every object once (manual dependency injection).
  Tests build the same graph with fakes (`test/helpers/fakes.dart`).

## Folder structure

```
lib/
  main.dart                 start-up: Sentry, services, first frame, then background sync
  app.dart                  MaterialApp: EN/AR, RTL, which screen to show (update / login / home)
  app_services.dart         creates and connects all objects
  core/
    env/                    flavour settings (API URL, Sentry DSN, pins) from config/<env>.json
    geo/geofence.dart       haversine distance + 200 m rule
    location/               ONE GPS fix per check-in (no continuous GPS)
    monitoring/telemetry    Sentry events: checkin_success / checkin_failure / sync_delay
    storage/                session token in Keystore / Keychain
    version/                "1.9.0 < 1.10.0" comparison for forced update
  domain/
    models/                 Session, Store, CheckIn (+ SyncStatus), IncentiveProgress, AppConfig
    sync/sync_engine.dart   sends the queue: idempotency, retry/backoff, no double send
  data/
    api/fieldpulse_api.dart every HTTP call in one file; errors mapped to retry / give up / re-login
    db/                     SQLite schema, CheckInQueue (offline queue), CacheStore (key/value)
    repositories/           auth, stores, check-ins, incentives, config, settings
    sync/background_sync    WorkManager (Android) / BGTaskScheduler (iOS)
  features/                 screens + view models (auth, stores, visits, incentives, settings, config)
  l10n/                     app_en.arb, app_ar.arb (+ generated classes)
```

## Offline sync design

The rule that matters most: **payroll pays per check-in, so a check-in must never be lost or counted twice.**

1. **Save first, send second.** Tapping *Check in* takes one GPS fix, applies the 200 m rule, and **writes the
   check-in to SQLite before any network call**. If the phone dies one second later, the check-in is still there.
2. **Idempotency key.** Each check-in gets a UUID v4 when it is created. It is the row's primary key, it is sent in
   the `Idempotency-Key` header and in the body, and it is **the same on every retry**. If the server saved it but
   the reply was lost on weak data, the retry is recognised as a duplicate (`200`/`409`) and not stored twice.
3. **Status per check-in**, shown in the Today tab:
   `pending → syncing → synced`, or `failed` (will retry), or `rejected` (server said no; never retried).
4. **When we sync:** right after a check-in, when connectivity comes back, when the app returns to the
   foreground, when the rep taps *Sync now*/*Retry*, and in the background:
   * one-off WorkManager task with a "network connected" constraint after an offline check-in, so it is sent even if
     the app is closed,
   * a periodic 15-minute task as a safety net.
5. **Errors:**
   | Response | Meaning | Action |
   |---|---|---|
   | 2xx / 409 | saved (409 = already have this key) | `synced` |
   | no network, timeout | — | `failed`, retry after 30 s, 1, 2, 4 … max 30 min; stop the batch (save battery) |
   | 5xx, 408, 429 | server trouble | `failed`, same backoff |
   | 401 | token expired | put back to `pending`, show login; data kept |
   | other 4xx (e.g. 422) | server refuses | `rejected`, no retry (retrying can't fix it), logged |
6. **No double send between the app and the background worker:** each row is *claimed* with
   `UPDATE … SET status='syncing' WHERE id=? AND status IN ('pending','failed')`. Only one sender gets
   `1 row changed`. Inside one isolate, concurrent `syncNow()` calls share one run.
7. **App killed mid-send:** rows stuck in `syncing` are reset to `pending` on next start (safe thanks to the key).
8. **Order:** oldest first. **Scope:** only the logged-in rep's rows. Logout never deletes unsent check-ins.
9. **One check-in per store per day:** after a check-in, the store shows *Checked in* and a second one the same
   day is blocked locally (a check-in the server rejected does not count).
10. **Device clock:** `checkedInAt` is the phone time; the server also records `serverReceivedAt`, so payroll can
    detect a wrong phone clock. The difference is reported as `sync_delay`.

Other offline behaviour: the store list, incentives and app-config are cached, so the rep can still see stores and
check in without signal (an "Offline. Showing saved data." banner is shown).

## Quality targets — how they are met

| Target | How |
|---|---|
| Crash-free ≥ 99.5% | Sentry crash reporting (Dart + native), readable stack traces (R8 mapping, Dart symbols, dSYM), staged rollout to 10% first so a crash spike is caught early; config parsing tolerates missing fields |
| Cold start < 2 s | first frame needs only local reads (secure storage + SQLite); network (config, sync) starts after; WorkManager registered after `runApp`; measure with `scripts/measure-startup.sh` |
| Battery | no location stream: one `getCurrentPosition` per check-in, store list uses last-known position; sync stops on the first network error; background work only with network |
| Android 8 / iOS 15 | `minSdk = 26`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0` |
| Accessibility | semantics labels on status chips/buttons, live region for errors, 48 dp tap targets, scrollable layouts; UI tests at **200% text** in EN and AR + Flutter's tap-target/label guidelines |
| 10% first | Play staged rollout `rollout: 0.1`, App Store phased release (RELEASE.md) |

## Security

* Token in **Android Keystore** (flutter_secure_storage: AES-GCM key wrapped by a Keystore RSA key) / **iOS Keychain**
  (`first_unlock_this_device`: readable by background sync, never copied to another device).
* Android backup off for the DB and prefs (a restored queue could be sent twice from two phones).
* Prod: HTTPS only (`usesCleartextTraffic=false`); optional **certificate pinning** via `CERT_PINS`.
* Mock-location (fake GPS) check-ins are rejected (`Position.isMocked`).
* No personal data sent to Sentry (`sendDefaultPii = false`).

## Choices we rejected (and why)

| Rejected | Why |
|---|---|
| Riverpod / Bloc / GetX | Fine tools, but extra concepts for a small app and a team that will maintain it; `ChangeNotifier` + `ListenableBuilder` are built into Flutter |
| Drift / Isar / Hive | Drift needs code generation; Hive/Isar are not relational. Plain SQL in one small file is easy to read and to test with an in-memory database |
| get_it / injectable | One `AppServices` class is enough and shows the whole graph in one place |
| Continuous location tracking | Battery target; the brief only needs location at check-in |
| Sending check-ins directly without a local queue | Loses data on weak networks; payroll impact |
| Server-generated ids for check-ins | A retry after a lost reply would create a duplicate; client UUID = idempotency key |
| Firebase Crashlytics | Needs a Firebase project + `google-services.json` per flavour; Sentry free tier works with one DSN and also handles Dart obfuscation symbols |
| Blocking start-up until `/app-config` answers | Breaks the 2 s cold start and offline start; cached config + refresh on start/resume instead |
| Separate `main_dev.dart` / `main_prod.dart` | One `main.dart` + `config/<env>.json` = less code to keep in sync |
| Firebase Remote Config for flags | The brief provides an app-config endpoint |
