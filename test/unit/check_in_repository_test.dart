import 'package:fieldpulse/core/location/location_service.dart';
import 'package:fieldpulse/data/repositories/check_in_repository.dart';
import 'package:fieldpulse/domain/models/check_in.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('at the store + online -> saved and synced at once', () async {
    final t = await buildTestServices(loggedIn: testSession);
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores.first,
    );
    expect(r.isSaved, isTrue);
    expect(r.checkIn!.status, SyncStatus.synced);
    expect(t.api.sentKeys, [r.checkIn!.idempotencyKey]);
  });

  test('550 m away -> blocked by the 200 m rule, nothing saved', () async {
    final t = await buildTestServices(locationMode: LocationMode.farFromStore);
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores.first,
    );
    expect(r.block, CheckInBlock.tooFar);
    expect(r.distanceM, greaterThan(200));
    expect(await t.services.checkIns.today('rep-001'), isEmpty);
  });

  test(
    'offline -> saved as failed (queued), then synced when back online',
    () async {
      final t = await buildTestServices();
      t.api.offline = true;
      final r = await t.services.checkIns.checkIn(
        repId: 'rep-001',
        store: testStores.first,
      );
      expect(r.isSaved, isTrue);
      expect(r.checkIn!.status, SyncStatus.failed);
      expect(await t.services.checkIns.unsyncedCount('rep-001'), 1);

      t.api.offline = false;
      await t.services.checkIns.retry(r.checkIn!.id, 'rep-001');
      final visits = await t.services.checkIns.today('rep-001');
      expect(visits.single.status, SyncStatus.synced);
    },
  );

  test(
    'second check-in at the same store on the same day is blocked',
    () async {
      final t = await buildTestServices();
      await t.services.checkIns.checkIn(
        repId: 'rep-001',
        store: testStores.first,
      );
      final second = await t.services.checkIns.checkIn(
        repId: 'rep-001',
        store: testStores.first,
      );
      expect(second.block, CheckInBlock.alreadyCheckedIn);
      expect(await t.services.checkIns.today('rep-001'), hasLength(1));
    },
  );

  test('a different store is allowed right after', () async {
    final t = await buildTestServices();
    await t.services.checkIns.checkIn(repId: 'rep-001', store: testStores[0]);
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores[1],
    );
    expect(r.isSaved, isTrue);
  });

  CheckIn earlier(DateTime at, {SyncStatus status = SyncStatus.synced}) =>
      CheckIn(
        id: 'old-${at.millisecondsSinceEpoch}',
        repId: 'rep-001',
        storeId: testStores.first.id,
        storeName: testStores.first.name,
        lat: testStores.first.lat,
        lng: testStores.first.lng,
        accuracyM: 5,
        distanceM: 10,
        checkedInAt: at.toUtc(),
        status: status,
      );

  test('a check-in from yesterday does not block today', () async {
    final t = await buildTestServices();
    final now = DateTime.now();
    final yesterday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(hours: 2));
    await t.services.checkIns.queue.add(earlier(yesterday));
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores.first,
    );
    expect(r.isSaved, isTrue);
  });

  test('a check-in rejected by the server does not block a new one', () async {
    final t = await buildTestServices();
    await t.services.checkIns.queue.add(
      earlier(DateTime.now(), status: SyncStatus.rejected),
    );
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores.first,
    );
    expect(r.isSaved, isTrue);
  });

  test(
    'checked-in store ids for today drive the "Checked in" button',
    () async {
      final t = await buildTestServices();
      await t.services.checkIns.checkIn(repId: 'rep-001', store: testStores[0]);
      expect(await t.services.checkIns.checkedInStoreIdsToday('rep-001'), {
        testStores[0].id,
      });
    },
  );
}
