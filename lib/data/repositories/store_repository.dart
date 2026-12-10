import '../../core/geo/geofence.dart';
import '../../core/location/location_service.dart';
import '../../domain/models/store.dart';
import '../api/fieldpulse_api.dart';
import '../db/cache_store.dart';

class StoreWithDistance {
  const StoreWithDistance(this.store, this.distanceM);
  final Store store;
  final double? distanceM;
}

class StoresResult {
  const StoresResult(this.stores, {required this.fromCache});
  final List<StoreWithDistance> stores;
  final bool fromCache; // true = offline, showing the last saved list
}

/// Nearby stores. Online: from the API, then saved. Offline: the last saved list,
/// so the rep can still check in with no signal.
class StoreRepository {
  StoreRepository({
    required this.api,
    required this.cache,
    required this.location,
  });
  final FieldPulseApi api;
  final CacheStore cache;
  final LocationService location;

  static const _cacheKey = 'stores.v1';

  Future<StoresResult> nearby() async {
    RepLocation? here;
    try {
      here = await location.roughPosition();
    } catch (_) {
      here = null; // no permission yet: still show the cached list
    }

    List<Store> stores;
    var fromCache = false;
    try {
      final pos = here ?? LocationService.demoCentre;
      stores = await api.nearbyStores(pos.lat, pos.lng);
      await cache.putJson(_cacheKey, stores.map((s) => s.toJson()).toList());
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) rethrow;
      final saved = await cache.getJson(_cacheKey) as List?;
      if (saved == null) rethrow;
      stores = saved
          .map((e) => Store.fromJson(e as Map<String, dynamic>))
          .toList();
      fromCache = true;
    }

    final withDistance =
        stores
            .map(
              (s) => StoreWithDistance(
                s,
                here == null
                    ? null
                    : distanceInMeters(here.lat, here.lng, s.lat, s.lng),
              ),
            )
            .toList()
          ..sort((a, b) => (a.distanceM ?? 0).compareTo(b.distanceM ?? 0));
    return StoresResult(withDistance, fromCache: fromCache);
  }
}
