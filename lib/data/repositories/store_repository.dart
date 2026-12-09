import 'dart:math' as math;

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
    this.placeStoresAroundRep = false,
  });
  final FieldPulseApi api;
  final CacheStore cache;
  final LocationService location;

  /// Demo builds only (dev/staging): the mock stores are in Dubai, so with real GPS
  /// they are moved to where the rep is, keeping their distances from each other.
  /// Then the 200 m rule can be shown anywhere with real GPS. Never on in prod.
  final bool placeStoresAroundRep;

  static const _cacheKey = 'stores.v1';
  static const _anchorKey = 'demo.store_anchor';

  /// "Move demo stores to my location": the next list is placed around the rep again.
  Future<void> resetDemoPlacement() => cache.remove(_anchorKey);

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

    if (placeStoresAroundRep &&
        location.mode == LocationMode.realGps &&
        here != null &&
        stores.isNotEmpty) {
      stores = await _placeAround(stores, here);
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

  /// The first store goes to a saved point (where the rep was the first time),
  /// the others keep their real north/east distance from it. The point is saved,
  /// so the stores stay still while the rep walks away from them.
  Future<List<Store>> _placeAround(List<Store> stores, RepLocation here) async {
    final saved = await cache.getJson(_anchorKey) as Map?;
    final anchorLat = (saved?['lat'] as num?)?.toDouble() ?? here.lat;
    final anchorLng = (saved?['lng'] as num?)?.toDouble() ?? here.lng;
    if (saved == null) {
      await cache.putJson(_anchorKey, {'lat': anchorLat, 'lng': anchorLng});
    }

    double cosDeg(double d) => math.cos(d * math.pi / 180);
    final first = stores.first;
    return [
      for (final s in stores)
        Store(
          id: s.id,
          name: s.name,
          nameAr: s.nameAr,
          address: s.address,
          lat: anchorLat + (s.lat - first.lat),
          lng:
              anchorLng +
              (s.lng - first.lng) * cosDeg(first.lat) / cosDeg(anchorLat),
        ),
    ];
  }
}
