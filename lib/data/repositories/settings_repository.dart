import '../../core/location/location_service.dart';
import '../db/cache_store.dart';

/// User settings saved on the phone: language and (dev only) location mode.
class SettingsRepository {
  SettingsRepository(this.cache);
  final CacheStore cache;

  Future<String?> language() => cache.getString('settings.language');
  Future<void> setLanguage(String code) =>
      cache.putString('settings.language', code);

  Future<LocationMode> locationMode() async {
    final v = await cache.getString('settings.location_mode');
    return LocationMode.values.firstWhere(
      (m) => m.name == v,
      orElse: () => LocationMode.realGps,
    );
  }

  Future<void> setLocationMode(LocationMode m) =>
      cache.putString('settings.location_mode', m.name);
}
