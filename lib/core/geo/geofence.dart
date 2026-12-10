import 'dart:math' as math;

/// Great-circle distance in metres (haversine). Accurate to well under 1 m at 200 m scale.
double distanceInMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusM = 6371008.8; // mean Earth radius (IUGG)
  double rad(double deg) => deg * math.pi / 180.0;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusM * c;
}

enum GeofenceRejection { tooFar, mockedLocation, invalidCoordinates }

class GeofenceResult {
  const GeofenceResult._(this.distanceM, this.rejection);
  final double distanceM;
  final GeofenceRejection? rejection;
  bool get allowed => rejection == null;
}

/// Business rule: a check-in more than [maxDistanceM] from the store is rejected.
/// Exactly 200.0 m is allowed ("more than 200 m" is rejected).
class GeofencePolicy {
  const GeofencePolicy({this.maxDistanceM = 200, this.rejectMocked = true});

  final double maxDistanceM;
  final bool rejectMocked;

  GeofenceResult evaluate({
    required double repLat,
    required double repLng,
    required double storeLat,
    required double storeLng,
    bool isMocked = false,
  }) {
    if (!_valid(repLat, repLng) || !_valid(storeLat, storeLng)) {
      return const GeofenceResult._(
        double.nan,
        GeofenceRejection.invalidCoordinates,
      );
    }
    final d = distanceInMeters(repLat, repLng, storeLat, storeLng);
    if (rejectMocked && isMocked) {
      return GeofenceResult._(d, GeofenceRejection.mockedLocation);
    }
    if (d > maxDistanceM) return GeofenceResult._(d, GeofenceRejection.tooFar);
    return GeofenceResult._(d, null);
  }

  static bool _valid(double lat, double lng) =>
      lat.isFinite && lng.isFinite && lat.abs() <= 90 && lng.abs() <= 180;
}
