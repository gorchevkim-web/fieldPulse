import 'package:sqflite/sqflite.dart';

import 'core/env/env.dart';
import 'core/location/location_service.dart';
import 'core/monitoring/telemetry.dart';
import 'core/storage/secure_session_store.dart';
import 'data/api/fieldpulse_api.dart';
import 'data/db/app_database.dart';
import 'data/db/cache_store.dart';
import 'data/db/check_in_queue.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/check_in_repository.dart';
import 'data/repositories/config_repository.dart';
import 'data/repositories/incentive_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/store_repository.dart';
import 'data/sync/background_sync.dart';
import 'domain/sync/sync_engine.dart';

/// Creates every object the app needs, ONCE, in one place ("manual dependency injection").
/// Screens get what they need from here. Tests build their own with fakes.
class AppServices {
  AppServices({
    required this.env,
    required this.telemetry,
    required this.auth,
    required this.stores,
    required this.checkIns,
    required this.incentives,
    required this.config,
    required this.settings,
    required this.location,
  });

  final Env env;
  final Telemetry telemetry;
  final AuthRepository auth;
  final StoreRepository stores;
  final CheckInRepository checkIns;
  final IncentiveRepository incentives;
  final ConfigRepository config;
  final SettingsRepository settings;
  final LocationService location;

  static Future<AppServices> create(Env env, {Database? database}) async {
    final db = database ?? await AppDatabase.open();
    final cache = CacheStore(db);
    final queue = CheckInQueue(db);
    final telemetry = Telemetry(enabled: env.sentryDsn.isNotEmpty);
    final settings = SettingsRepository(cache);
    final location = LocationService(
      mode: env.allowLocationOverride
          ? await settings.locationMode()
          : LocationMode.realGps,
    );

    late final AuthRepository auth;
    final api = FieldPulseApi(
      baseUrl: env.apiBaseUrl,
      certPins: env.certPins,
      tokenProvider: () => auth.token(),
    );
    auth = AuthRepository(api: api, store: SecureSessionStore());

    // Any row left "syncing" by a killed app goes back to "pending".
    await queue.recoverStuck();

    final engine = SyncEngine(
      queue: queue,
      send: api.sendCheckIn,
      telemetry: telemetry,
    );
    return AppServices(
      env: env,
      telemetry: telemetry,
      auth: auth,
      stores: StoreRepository(
        api: api,
        cache: cache,
        location: location,
        placeStoresAroundRep: env.allowLocationOverride,
      ),
      checkIns: CheckInRepository(
        queue: queue,
        engine: engine,
        location: location,
        telemetry: telemetry,
        scheduleBackgroundSync: BackgroundSync.scheduleOneOff,
      ),
      incentives: IncentiveRepository(api: api, cache: cache),
      config: ConfigRepository(api: api, cache: cache),
      settings: settings,
      location: location,
    );
  }
}
