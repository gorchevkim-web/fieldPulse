import 'package:fieldpulse/app_services.dart';
import 'package:fieldpulse/core/env/env.dart';
import 'package:fieldpulse/core/location/location_service.dart';
import 'package:fieldpulse/core/monitoring/telemetry.dart';
import 'package:fieldpulse/core/storage/secure_session_store.dart';
import 'package:fieldpulse/data/api/fieldpulse_api.dart';
import 'package:fieldpulse/data/db/app_database.dart';
import 'package:fieldpulse/data/db/cache_store.dart';
import 'package:fieldpulse/data/db/check_in_queue.dart';
import 'package:fieldpulse/data/repositories/auth_repository.dart';
import 'package:fieldpulse/data/repositories/check_in_repository.dart';
import 'package:fieldpulse/data/repositories/config_repository.dart';
import 'package:fieldpulse/data/repositories/incentive_repository.dart';
import 'package:fieldpulse/data/repositories/settings_repository.dart';
import 'package:fieldpulse/data/repositories/store_repository.dart';
import 'package:fieldpulse/domain/models/app_config.dart';
import 'package:fieldpulse/domain/models/check_in.dart';
import 'package:fieldpulse/domain/models/incentive.dart';
import 'package:fieldpulse/domain/models/session.dart';
import 'package:fieldpulse/domain/models/store.dart';
import 'package:fieldpulse/domain/sync/sync_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// In-memory SQLite (real SQL, nothing written to disk).
/// "NoIsolate" so it also works inside widget tests' fake time.
Future<Database> openTestDb() async {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.version,
      onCreate: (db, _) => AppDatabase.createSchema(db),
      singleInstance: false,
    ),
  );
}

const testStores = [
  Store(
    id: 'st-101',
    name: 'Carrefour MoE',
    nameAr: 'كارفور مول الإمارات',
    address: 'Al Barsha 1, Dubai',
    lat: 25.1181,
    lng: 55.2006,
  ),
  Store(
    id: 'st-102',
    name: 'Lulu Al Barsha',
    nameAr: 'لولو البرشاء',
    address: 'Al Barsha 1, Dubai',
    lat: 25.1100,
    lng: 55.1960,
  ),
];

final testSession = Session(
  token: 't0k3n',
  expiresAt: DateTime.utc(2099),
  repId: 'rep-001',
  repName: 'Omar Haddad',
);

/// Fake backend: no network. Tests can switch it offline or change the config.
class FakeApi extends FieldPulseApi {
  FakeApi() : super(baseUrl: 'http://fake', tokenProvider: () async => 't0k3n');

  bool offline = false;
  AppConfig config = const AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    storeUrlAndroid: '',
    storeUrlIos: '',
    featureFlags: {'incentives': true, 'todayVisits': true},
  );
  final List<String> sentKeys = [];

  void _checkNet() {
    if (offline) throw ApiException(ApiErrorKind.network, 'offline');
  }

  @override
  Future<Session> login(String email, String password) async {
    _checkNet();
    if (password != 'secret123') {
      throw ApiException(ApiErrorKind.unauthorized, 'bad', statusCode: 401);
    }
    return testSession;
  }

  @override
  Future<List<Store>> nearbyStores(double lat, double lng) async {
    _checkNet();
    return testStores;
  }

  @override
  Future<String?> sendCheckIn(CheckIn checkIn) async {
    _checkNet();
    sentKeys.add(checkIn.idempotencyKey);
    return 'srv-${checkIn.id.substring(0, 4)}';
  }

  @override
  Future<IncentiveProgress> incentives() async {
    _checkNet();
    return const IncentiveProgress(
      month: '2026-12',
      targetCheckIns: 220,
      achievedCheckIns: 134,
      earnedAmount: 1340,
      potentialAmount: 2600,
      currency: 'AED',
    );
  }

  @override
  Future<AppConfig> appConfig() async {
    _checkNet();
    return config;
  }
}

class MemorySessionStore implements SessionStore {
  MemorySessionStore([this.session]);
  Session? session;
  @override
  Future<Session?> read() async => session;
  @override
  Future<void> write(Session s) async => session = s;
  @override
  Future<void> clear() async => session = null;
}

/// Builds the full AppServices with fakes, exactly like the real app wires it.
Future<({AppServices services, FakeApi api})> buildTestServices({
  Session? loggedIn,
  LocationMode locationMode = LocationMode.atStore,
}) async {
  final db = await openTestDb();
  final api = FakeApi();
  final cache = CacheStore(db);
  final queue = CheckInQueue(db);
  final telemetry = Telemetry(enabled: false);
  final location = LocationService(mode: locationMode);
  const env = Env(
    flavor: Flavor.dev,
    apiBaseUrl: 'http://fake',
    sentryDsn: '',
    certPins: [],
    allowLocationOverride: true,
  );
  final services = AppServices(
    env: env,
    telemetry: telemetry,
    auth: AuthRepository(api: api, store: MemorySessionStore(loggedIn)),
    stores: StoreRepository(api: api, cache: cache, location: location),
    checkIns: CheckInRepository(
      queue: queue,
      engine: SyncEngine(
        queue: queue,
        send: api.sendCheckIn,
        telemetry: telemetry,
      ),
      location: location,
      telemetry: telemetry,
      scheduleBackgroundSync: () async {},
    ),
    incentives: IncentiveRepository(api: api, cache: cache),
    config: ConfigRepository(api: api, cache: cache),
    settings: SettingsRepository(cache),
    location: location,
  );
  return (services: services, api: api);
}
