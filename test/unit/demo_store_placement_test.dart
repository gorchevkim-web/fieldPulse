import 'package:fieldpulse/core/geo/geofence.dart';
import 'package:fieldpulse/core/location/location_service.dart';
import 'package:fieldpulse/data/db/cache_store.dart';
import 'package:fieldpulse/data/repositories/store_repository.dart';
import 'package:fieldpulse/domain/models/store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Real-GPS location that the test can move around (no device GPS needed).
class MovableLocation extends LocationService {
  MovableLocation(this.here) : super(mode: LocationMode.realGps);
  RepLocation here;

  @override
  Future<RepLocation> roughPosition() async => here;

  @override
  Future<RepLocation> positionForCheckIn(Store store) async => here;
}

/// Demo builds: the Dubai mock stores are placed around the rep's real location.
void main() {
  const lahore = RepLocation(31.5204, 74.3587);
  // ~300 m north of Lahore point.
  const lahore300mNorth = RepLocation(31.5204 + 0.0027, 74.3587);

  Future<({StoreRepository repo, MovableLocation location})> build({
    required bool placeAround,
  }) async {
    final db = await openTestDb();
    final location = MovableLocation(lahore);
    final repo = StoreRepository(
      api: FakeApi(),
      cache: CacheStore(db),
      location: location,
      placeStoresAroundRep: placeAround,
    );
    return (repo: repo, location: location);
  }

  final dubaiGap = distanceInMeters(
    testStores[0].lat,
    testStores[0].lng,
    testStores[1].lat,
    testStores[1].lng,
  );

  test(
    'first store is placed at the rep; distances between stores kept',
    () async {
      final b = await build(placeAround: true);
      final list = (await b.repo.nearby()).stores;
      expect(list.first.store.id, 'st-101');
      expect(list.first.distanceM, closeTo(0, 1));
      final gap = distanceInMeters(
        list[0].store.lat,
        list[0].store.lng,
        list[1].store.lat,
        list[1].store.lng,
      );
      expect(gap, closeTo(dubaiGap, dubaiGap * 0.01));
    },
  );

  test(
    'stores stay still when the rep walks away (200 m rule works)',
    () async {
      final b = await build(placeAround: true);
      await b.repo.nearby();
      b.location.here = lahore300mNorth;
      final list = (await b.repo.nearby()).stores;
      final st101 = list.firstWhere((s) => s.store.id == 'st-101');
      expect(st101.distanceM, closeTo(300, 10));
      expect(
        const GeofencePolicy()
            .evaluate(
              repLat: lahore300mNorth.lat,
              repLng: lahore300mNorth.lng,
              storeLat: st101.store.lat,
              storeLng: st101.store.lng,
            )
            .allowed,
        isFalse,
      );
    },
  );

  test(
    '"Move demo stores to my location" places them at the new spot',
    () async {
      final b = await build(placeAround: true);
      await b.repo.nearby();
      b.location.here = lahore300mNorth;
      await b.repo.resetDemoPlacement();
      final list = (await b.repo.nearby()).stores;
      expect(list.first.store.id, 'st-101');
      expect(list.first.distanceM, closeTo(0, 1));
    },
  );

  test('prod (placement off): stores keep their real coordinates', () async {
    final b = await build(placeAround: false);
    final list = (await b.repo.nearby()).stores;
    expect(list.first.store.lat, testStores.first.lat);
    expect(list.first.distanceM, greaterThan(1000000)); // Lahore to Dubai
  });
}
