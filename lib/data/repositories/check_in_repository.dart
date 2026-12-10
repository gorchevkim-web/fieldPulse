import 'package:uuid/uuid.dart';

import '../../core/geo/geofence.dart';
import '../../core/location/location_service.dart';
import '../../core/monitoring/telemetry.dart';
import '../../domain/models/check_in.dart';
import '../../domain/models/store.dart';
import '../../domain/sync/sync_engine.dart';
import '../db/check_in_queue.dart';

/// Why a check-in was NOT recorded.
enum CheckInBlock {
  tooFar,
  mockedLocation,
  alreadyCheckedIn,
  locationOff,
  permissionDenied,
  gpsTimeout,
}

/// Result of tapping "Check in". Either saved (maybe not yet synced) or blocked.
class CheckInOutcome {
  const CheckInOutcome.saved(this.checkIn) : block = null, distanceM = null;
  const CheckInOutcome.blocked(this.block, {this.distanceM}) : checkIn = null;

  final CheckIn? checkIn;
  final CheckInBlock? block;
  final double? distanceM;
  bool get isSaved => checkIn != null;
}

class CheckInRepository {
  CheckInRepository({
    required this.queue,
    required this.engine,
    required this.location,
    required this.telemetry,
    required this.scheduleBackgroundSync,
    this.policy = const GeofencePolicy(),
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final CheckInQueue queue;
  final SyncEngine engine;
  final LocationService location;
  final Telemetry telemetry;
  final GeofencePolicy policy;

  /// Current time. Tests pass a fixed clock so screenshots don't change minute to minute.
  final DateTime Function() _now;

  /// Asks the OS to run a sync when the network is back (WorkManager / BGTask).
  final Future<void> Function() scheduleBackgroundSync;

  static const _uuid = Uuid();

  /// Steps:
  ///  1. One check-in per store per day: block a second one (rejected ones don't count).
  ///  2. Take ONE GPS fix.
  ///  3. Apply the 200 m rule.
  ///  4. Save to the local queue with a new idempotency key (works offline).
  ///  5. Try to send now; if it fails the background worker sends it later.
  Future<CheckInOutcome> checkIn({
    required String repId,
    required Store store,
  }) async {
    final last = await queue.lastAtStore(repId, store.id);
    final now = _now().toUtc();
    if (last != null && isSameLocalDay(last.checkedInAt, now)) {
      telemetry.checkInFailure(reason: 'already_checked_in', storeId: store.id);
      return const CheckInOutcome.blocked(CheckInBlock.alreadyCheckedIn);
    }

    final RepLocation here;
    try {
      here = await location.positionForCheckIn(store);
    } on LocationException catch (e) {
      final block = switch (e.reason) {
        LocationFailure.serviceOff => CheckInBlock.locationOff,
        LocationFailure.timeout => CheckInBlock.gpsTimeout,
        _ => CheckInBlock.permissionDenied,
      };
      telemetry.checkInFailure(reason: block.name, storeId: store.id);
      return CheckInOutcome.blocked(block);
    }

    final result = policy.evaluate(
      repLat: here.lat,
      repLng: here.lng,
      storeLat: store.lat,
      storeLng: store.lng,
      isMocked: here.isMocked,
    );
    if (!result.allowed) {
      final block = result.rejection == GeofenceRejection.mockedLocation
          ? CheckInBlock.mockedLocation
          : CheckInBlock.tooFar;
      telemetry.checkInFailure(
        reason: block.name,
        storeId: store.id,
        distanceM: result.distanceM,
      );
      return CheckInOutcome.blocked(block, distanceM: result.distanceM);
    }

    final checkIn = CheckIn(
      id: _uuid.v4(), // idempotency key, created ONCE, reused on every retry
      repId: repId,
      storeId: store.id,
      storeName: store.name,
      lat: here.lat,
      lng: here.lng,
      accuracyM: here.accuracyM,
      distanceM: result.distanceM,
      checkedInAt: now,
    );
    await queue.add(checkIn); // saved on the phone BEFORE any network call

    final sync = await engine.syncNow(repId);
    telemetry.checkInSuccess(
      storeId: store.id,
      distanceM: result.distanceM,
      online: sync.sent > 0,
    );
    if (sync.sent == 0) await scheduleBackgroundSync();

    return CheckInOutcome.saved((await queue.byId(checkIn.id)) ?? checkIn);
  }

  Future<List<CheckIn>> today(String repId) => queue.forDay(repId, _now());

  Future<SyncResult> syncNow(String repId) async {
    final r = await engine.syncNow(repId);
    if (r.failed > 0) await scheduleBackgroundSync();
    return r;
  }

  Future<void> retry(String id, String repId) async {
    await queue.retryNow(id);
    await syncNow(repId);
  }

  /// "Sync now" button: the rep asked, so skip the backoff wait for failed rows.
  /// Automatic (background) syncs keep the backoff to save battery and data.
  Future<SyncResult> syncAllNow(String repId) async {
    await queue.retryAllNow(repId);
    return syncNow(repId);
  }

  /// Store ids the rep already checked in at today (not counting rejected ones).
  Future<Set<String>> checkedInStoreIdsToday(String repId) async => {
    for (final c in await today(repId))
      if (c.status != SyncStatus.rejected) c.storeId,
  };

  Future<int> unsyncedCount(String repId) => queue.countUnsynced(repId);
}

/// True when both moments fall on the same calendar day on this phone.
bool isSameLocalDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
