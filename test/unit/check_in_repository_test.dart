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

  test('double tap at the same store within 10 minutes is blocked', () async {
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
  });

  test('a different store is allowed right after', () async {
    final t = await buildTestServices();
    await t.services.checkIns.checkIn(repId: 'rep-001', store: testStores[0]);
    final r = await t.services.checkIns.checkIn(
      repId: 'rep-001',
      store: testStores[1],
    );
    expect(r.isSaved, isTrue);
  });
}
