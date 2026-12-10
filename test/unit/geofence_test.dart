import 'package:fieldpulse/core/geo/geofence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const store = (lat: 25.1181, lng: 55.2006); // Carrefour MoE, Dubai
  const policy = GeofencePolicy();

  // 1 degree of latitude ≈ 111,195 m, so metres -> degrees:
  double north(double metres) => store.lat + metres / 111195.0;

  group('distanceInMeters', () {
    test('same point is 0 m', () {
      expect(distanceInMeters(store.lat, store.lng, store.lat, store.lng), 0);
    });

    test(
      'known city distance: Dubai Mall -> Mall of the Emirates ≈ 11.8 km',
      () {
        final d = distanceInMeters(25.1975, 55.2796, 25.1181, 55.2006);
        expect(d, closeTo(11800, 600));
      },
    );

    test('is symmetric', () {
      final a = distanceInMeters(25.0, 55.0, 25.01, 55.02);
      final b = distanceInMeters(25.01, 55.02, 25.0, 55.0);
      expect(a, closeTo(b, 1e-6));
    });

    test('150 m north is measured as ~150 m', () {
      expect(
        distanceInMeters(north(150), store.lng, store.lat, store.lng),
        closeTo(150, 1),
      );
    });
  });

  group('GeofencePolicy (200 m rule)', () {
    GeofenceResult at(double metresNorth, {bool mocked = false}) =>
        policy.evaluate(
          repLat: north(metresNorth),
          repLng: store.lng,
          storeLat: store.lat,
          storeLng: store.lng,
          isMocked: mocked,
        );

    test('inside 200 m is allowed', () {
      expect(at(50).allowed, isTrue);
      expect(at(199).allowed, isTrue);
    });

    test(
      'exactly at the store is allowed',
      () => expect(at(0).allowed, isTrue),
    );

    test('more than 200 m is rejected as tooFar', () {
      final r = at(201);
      expect(r.allowed, isFalse);
      expect(r.rejection, GeofenceRejection.tooFar);
      expect(r.distanceM, closeTo(201, 1));
    });

    test(
      'far away (5 km) is rejected',
      () => expect(at(5000).allowed, isFalse),
    );

    test('mocked GPS is rejected even when close', () {
      expect(at(10, mocked: true).rejection, GeofenceRejection.mockedLocation);
    });

    test('invalid coordinates are rejected', () {
      final r = policy.evaluate(
        repLat: 999,
        repLng: 0,
        storeLat: store.lat,
        storeLng: store.lng,
      );
      expect(r.rejection, GeofenceRejection.invalidCoordinates);
    });

    test('works across the date line / hemispheres without NaN', () {
      final d = distanceInMeters(-33.8688, 151.2093, 40.7128, -74.0060);
      expect(d.isFinite, isTrue);
      expect(d, greaterThan(15000000));
    });
  });
}
