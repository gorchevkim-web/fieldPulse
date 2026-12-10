import '../../domain/models/app_config.dart';
import '../api/fieldpulse_api.dart';
import '../db/cache_store.dart';

/// Remote config (forced update + feature flags).
///
/// Cold start must be < 2 s, so we NEVER wait for the network before showing the app:
///  * start with the last saved config (instant),
///  * download the fresh one in the background,
///  * if it says "update required" the update screen appears straight away.
class ConfigRepository {
  ConfigRepository({required this.api, required this.cache});
  final FieldPulseApi api;
  final CacheStore cache;

  static const _cacheKey = 'app_config.v1';

  Future<AppConfig> cached() async {
    final saved = await cache.getJson(_cacheKey);
    return saved == null
        ? AppConfig.fallback
        : AppConfig.fromJson(saved as Map<String, dynamic>);
  }

  /// Returns null when offline (keep using the cached one).
  Future<AppConfig?> refresh() async {
    try {
      final c = await api.appConfig();
      await cache.putJson(_cacheKey, c.toJson());
      return c;
    } on ApiException {
      return null;
    }
  }
}
