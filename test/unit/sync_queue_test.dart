import 'package:fieldpulse/core/monitoring/telemetry.dart';
import 'package:fieldpulse/data/api/fieldpulse_api.dart';
import 'package:fieldpulse/data/db/check_in_queue.dart';
import 'package:fieldpulse/domain/models/check_in.dart';
import 'package:fieldpulse/domain/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fakes.dart';

/// A fake server that remembers idempotency keys like the real one should.
/// It can be told to fail the next N calls with a given error.
class FakeServer {
  final Map<String, String> savedByKey = {}; // key -> server id
  final List<String> calls = []; // every key received, including retries
  final List<ApiException> failNext = [];
  Future<void> Function()? delay;

  Future<String?> send(CheckIn c) async {
    calls.add(c.idempotencyKey);
    if (delay != null) await delay!();
    if (failNext.isNotEmpty) throw failNext.removeAt(0);
    return savedByKey.putIfAbsent(
      c.idempotencyKey,
      () => 'srv-${savedByKey.length + 1}',
    );
  }
}

CheckIn makeCheckIn(String id, {int minutesAgo = 0}) => CheckIn(
  id: id,
  repId: 'rep-001',
  storeId: 'st-101',
  storeName: 'Carrefour',
  lat: 25.1181,
  lng: 55.2006,
  accuracyM: 5,
  distanceM: 12,
  checkedInAt: DateTime.utc(
    2026,
    12,
    9,
    9,
  ).subtract(Duration(minutes: minutesAgo)),
);

void main() {
  late Database db;
  late CheckInQueue queue;
  late FakeServer server;
  late DateTime now;
  late SyncEngine engine;

  setUp(() async {
    db = await openTestDb();
    queue = CheckInQueue(db);
    server = FakeServer();
    now = DateTime.utc(2026, 12, 9, 10);
    engine = SyncEngine(
      queue: queue,
      send: server.send,
      telemetry: Telemetry(enabled: false),
      clock: () => now,
    );
  });

  tearDown(() => db.close());

  Future<SyncStatus> statusOf(String id) async =>
      (await queue.byId(id))!.status;

  test('new check-in is stored as pending (offline-first)', () async {
    await queue.add(makeCheckIn('a'));
    expect(await statusOf('a'), SyncStatus.pending);
    expect(await queue.countUnsynced('rep-001'), 1);
  });

  test('adding the same idempotency key twice keeps ONE row', () async {
    await queue.add(makeCheckIn('a'));
    await queue.add(makeCheckIn('a'));
    final rows = await db.query('check_ins');
    expect(rows, hasLength(1));
  });

  test('sync sends pending items oldest first and marks them synced', () async {
    await queue.add(makeCheckIn('new', minutesAgo: 1));
    await queue.add(makeCheckIn('old', minutesAgo: 30));

    final r = await engine.syncNow('rep-001');

    expect(r.sent, 2);
    expect(server.calls, ['old', 'new']);
    expect(await statusOf('old'), SyncStatus.synced);
    expect((await queue.byId('old'))!.serverId, isNotNull);
    expect(await queue.countUnsynced('rep-001'), 0);
  });

  test('synced items are never sent again', () async {
    await queue.add(makeCheckIn('a'));
    await engine.syncNow('rep-001');
    await engine.syncNow('rep-001');
    expect(server.calls, ['a']);
  });

  test('network error -> failed with backoff, retry uses the SAME key, no duplicate', () async {
    await queue.add(makeCheckIn('a'));
    server.failNext.add(ApiException(ApiErrorKind.network, 'no signal'));

    final first = await engine.syncNow('rep-001');
    expect(first.failed, 1);
    final failed = (await queue.byId('a'))!;
    expect(failed.status, SyncStatus.failed);
    expect(failed.attempts, 1);
    expect(failed.nextAttemptAt, now.add(const Duration(seconds: 30)));

    // Before the backoff time: not retried.
    await engine.syncNow('rep-001');
    expect(server.calls, ['a']);

    // After the backoff time: retried with the same key, now synced.
    now = now.add(const Duration(seconds: 31));
    final second = await engine.syncNow('rep-001');
    expect(second.sent, 1);
    expect(server.calls, ['a', 'a']); // same key both times
    expect(server.savedByKey, hasLength(1)); // server stored it ONCE
    expect(await statusOf('a'), SyncStatus.synced);
  });

  test(
    'timeout AFTER server saved it: retry does not create a duplicate',
    () async {
      // Server receives and stores, but the reply is lost (weak mobile data).
      await queue.add(makeCheckIn('a'));
      server.savedByKey['a'] = 'srv-1';
      server.failNext.add(ApiException(ApiErrorKind.network, 'timeout'));
      await engine.syncNow('rep-001');
      now = now.add(const Duration(minutes: 5));
      await engine.syncNow('rep-001');
      expect(server.savedByKey, {'a': 'srv-1'});
      expect((await queue.byId('a'))!.serverId, 'srv-1');
    },
  );

  test(
    '5xx error is retried; network error stops the batch to save battery',
    () async {
      await queue.add(makeCheckIn('a', minutesAgo: 3));
      await queue.add(makeCheckIn('b', minutesAgo: 2));
      await queue.add(makeCheckIn('c', minutesAgo: 1));
      server.failNext
        ..add(ApiException(ApiErrorKind.server, '503', statusCode: 503))
        ..add(ApiException(ApiErrorKind.network, 'offline'));

      final r = await engine.syncNow('rep-001');

      expect(server.calls, [
        'a',
        'b',
      ]); // stopped after network error, 'c' not tried
      expect(r.failed, 2);
      expect(await statusOf('c'), SyncStatus.pending);
    },
  );

  test('4xx (e.g. 422) -> rejected and never retried', () async {
    await queue.add(makeCheckIn('a'));
    server.failNext.add(
      ApiException(ApiErrorKind.rejected, 'out of range', statusCode: 422),
    );

    final r = await engine.syncNow('rep-001');
    expect(r.rejected, 1);
    expect(await statusOf('a'), SyncStatus.rejected);

    now = now.add(const Duration(days: 1));
    await engine.syncNow('rep-001');
    expect(server.calls, ['a']);
  });

  test(
    '401 -> stops, item goes back to pending, needsLogin is reported',
    () async {
      await queue.add(makeCheckIn('a'));
      server.failNext.add(
        ApiException(ApiErrorKind.unauthorized, 'expired', statusCode: 401),
      );

      final r = await engine.syncNow('rep-001');
      expect(r.needsLogin, isTrue);
      expect(await statusOf('a'), SyncStatus.pending);
    },
  );

  test('two syncs at the same time send each check-in only once', () async {
    await queue.add(makeCheckIn('a'));
    await queue.add(makeCheckIn('b'));
    server.delay = () => Future<void>.delayed(const Duration(milliseconds: 20));

    await Future.wait([engine.syncNow('rep-001'), engine.syncNow('rep-001')]);

    expect(server.calls..sort(), ['a', 'b']);
  });

  test(
    'a second engine (background isolate) cannot claim a row already syncing',
    () async {
      await queue.add(makeCheckIn('a'));
      expect(await queue.claim('a'), isTrue);
      expect(await queue.claim('a'), isFalse);
    },
  );

  test(
    'rows stuck in "syncing" after an app kill are recovered to pending',
    () async {
      await queue.add(makeCheckIn('a'));
      await queue.claim('a');
      expect(await statusOf('a'), SyncStatus.syncing);
      expect(await queue.recoverStuck(), 1);
      expect(await statusOf('a'), SyncStatus.pending);
    },
  );

  test('only the logged-in rep\'s check-ins are synced', () async {
    await queue.add(makeCheckIn('mine'));
    await queue.add(
      CheckIn(
        id: 'other',
        repId: 'rep-999',
        storeId: 's',
        storeName: 's',
        lat: 0,
        lng: 0,
        accuracyM: 0,
        distanceM: 0,
        checkedInAt: now,
      ),
    );
    await engine.syncNow('rep-001');
    expect(server.calls, ['mine']);
  });

  test('backoff grows and is capped at 30 minutes', () {
    expect(SyncEngine.backoff(1), const Duration(seconds: 30));
    expect(SyncEngine.backoff(2), const Duration(minutes: 1));
    expect(SyncEngine.backoff(3), const Duration(minutes: 2));
    expect(SyncEngine.backoff(20), const Duration(minutes: 30));
  });

  test('manual retry makes a failed item due immediately', () async {
    await queue.add(makeCheckIn('a'));
    server.failNext.add(
      ApiException(ApiErrorKind.server, '500', statusCode: 500),
    );
    await engine.syncNow('rep-001');
    await queue.retryNow('a');
    await engine.syncNow('rep-001');
    expect(await statusOf('a'), SyncStatus.synced);
  });
}
