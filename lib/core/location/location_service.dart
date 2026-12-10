import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../domain/models/store.dart';

class RepLocation {
  const RepLocation(
    this.lat,
    this.lng, {
    this.accuracyM = 0,
    this.isMocked = false,
  });
  final double lat;
  final double lng;
  final double accuracyM;
  final bool isMocked;
}

enum LocationFailure {
  serviceOff,
  permissionDenied,
  permissionDeniedForever,
  timeout,
}

class LocationException implements Exception {
  LocationException(this.reason);
  final LocationFailure reason;
}

/// Demo helper (dev/staging builds only). The mock stores are in Dubai, so a tester
/// anywhere else can pretend to stand at the store, or 500 m away from it.
enum LocationMode { realGps, atStore, farFromStore }

/// Battery rule from the brief: NO continuous GPS.
/// We ask for ONE position when the rep taps "Check in" and then stop.
/// The store list uses the last known position (free, no GPS warm-up).
class LocationService {
  LocationService({this.mode = LocationMode.realGps});

  LocationMode mode;

  /// Centre of the mock stores, used for the store list in demo modes.
  static const demoCentre = RepLocation(25.1181, 55.2006);

  /// One fresh, accurate fix for a check-in.
  Future<RepLocation> positionForCheckIn(Store store) async {
    switch (mode) {
      case LocationMode.atStore:
        // ~30 m north of the store: inside the 200 m circle.
        return RepLocation(store.lat + 0.00027, store.lng, accuracyM: 8);
      case LocationMode.farFromStore:
        // ~550 m north of the store: outside the 200 m circle.
        return RepLocation(store.lat + 0.005, store.lng, accuracyM: 8);
      case LocationMode.realGps:
        await _ensurePermission();
        try {
          final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
          );
          return RepLocation(
            p.latitude,
            p.longitude,
            accuracyM: p.accuracy,
            isMocked: p.isMocked,
          );
        } on TimeoutException {
          throw LocationException(LocationFailure.timeout);
        }
    }
  }

  /// Cheap position for "nearby stores". Falls back to one fresh fix only if nothing is cached.
  Future<RepLocation> roughPosition() async {
    if (mode != LocationMode.realGps) return demoCentre;
    await _ensurePermission();
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) {
      return RepLocation(
        last.latitude,
        last.longitude,
        accuracyM: last.accuracy,
      );
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return RepLocation(p.latitude, p.longitude, accuracyM: p.accuracy);
  }

  Future<void> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException(LocationFailure.serviceOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException(LocationFailure.permissionDenied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(LocationFailure.permissionDeniedForever);
    }
  }
}
