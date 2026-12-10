import 'package:sqflite/sqflite.dart';

import '../../domain/models/check_in.dart';

/// The offline queue. Every check-in is written here FIRST (before any network call),
/// so nothing is lost if the app is killed or the phone has no signal.
class CheckInQueue {
  CheckInQueue(this._db);
  final Database _db;

  static const _table = 'check_ins';

  /// Saves a new check-in. If the same id already exists it is ignored (no duplicate).
  Future<void> add(CheckIn checkIn) => _db.insert(
    _table,
    checkIn.toRow(),
    conflictAlgorithm: ConflictAlgorithm.ignore,
  );

  /// Check-ins that should be sent now: pending ones, and failed ones whose retry time has come.
  Future<List<CheckIn>> dueForSync(String repId, DateTime now) async {
    final rows = await _db.query(
      _table,
      where:
          "rep_id = ? AND (status = 'pending' OR "
          "(status = 'failed' AND (next_attempt_at IS NULL OR next_attempt_at <= ?)))",
      whereArgs: [repId, now.toUtc().millisecondsSinceEpoch],
      orderBy: 'checked_in_at ASC', // oldest first = fair for payroll
    );
    return rows.map(CheckIn.fromRow).toList();
  }

  /// Marks a row as "syncing" only if it is still pending/failed.
  /// Returns false if another sync (e.g. the background worker) already took it.
  Future<bool> claim(String id) async {
    final changed = await _db.update(
      _table,
      {'status': SyncStatus.syncing.name},
      where: "id = ? AND status IN ('pending', 'failed')",
      whereArgs: [id],
    );
    return changed == 1;
  }

  Future<void> markSynced(
    String id, {
    String? serverId,
    required DateTime at,
  }) => _db.update(
    _table,
    {
      'status': SyncStatus.synced.name,
      'server_id': serverId,
      'synced_at': at.toUtc().millisecondsSinceEpoch,
      'last_error': null,
      'next_attempt_at': null,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> markFailed(
    String id, {
    required int attempts,
    required DateTime nextAttemptAt,
    required String error,
  }) => _db.update(
    _table,
    {
      'status': SyncStatus.failed.name,
      'attempts': attempts,
      'next_attempt_at': nextAttemptAt.toUtc().millisecondsSinceEpoch,
      'last_error': error,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> markRejected(
    String id, {
    required int attempts,
    required String error,
  }) => _db.update(
    _table,
    {
      'status': SyncStatus.rejected.name,
      'attempts': attempts,
      'last_error': error,
      'next_attempt_at': null,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Puts a "syncing" row back to "pending" (used when a sync is interrupted).
  Future<void> release(String id) => _db.update(
    _table,
    {'status': SyncStatus.pending.name},
    where: "id = ? AND status = 'syncing'",
    whereArgs: [id],
  );

  /// If the app was killed in the middle of sending, rows stay "syncing" forever.
  /// On start we put them back to "pending". Safe because the server de-duplicates by key.
  Future<int> recoverStuck() => _db.update(_table, {
    'status': SyncStatus.pending.name,
  }, where: "status = 'syncing'");

  /// Rep taps "Retry" on a failed row: send it on the next sync, no waiting.
  Future<void> retryNow(String id) => _db.update(
    _table,
    {'next_attempt_at': null},
    where: "id = ? AND status = 'failed'",
    whereArgs: [id],
  );

  /// Rep taps "Sync now": every failed row of this rep is due now, no waiting.
  Future<void> retryAllNow(String repId) => _db.update(
    _table,
    {'next_attempt_at': null},
    where: "rep_id = ? AND status = 'failed'",
    whereArgs: [repId],
  );

  /// Today's visits, in local time, newest first.
  Future<List<CheckIn>> forDay(String repId, DateTime localDay) async {
    final start = DateTime(localDay.year, localDay.month, localDay.day);
    final end = start.add(const Duration(days: 1));
    final rows = await _db.query(
      _table,
      where: 'rep_id = ? AND checked_in_at >= ? AND checked_in_at < ?',
      whereArgs: [
        repId,
        start.toUtc().millisecondsSinceEpoch,
        end.toUtc().millisecondsSinceEpoch,
      ],
      orderBy: 'checked_in_at DESC',
    );
    return rows.map(CheckIn.fromRow).toList();
  }

  /// Last check-in at a store (used to block accidental double check-ins).
  Future<CheckIn?> lastAtStore(String repId, String storeId) async {
    final rows = await _db.query(
      _table,
      where: "rep_id = ? AND store_id = ? AND status != 'rejected'",
      whereArgs: [repId, storeId],
      orderBy: 'checked_in_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : CheckIn.fromRow(rows.first);
  }

  Future<int> countUnsynced(String repId) async {
    final result = await _db.rawQuery(
      "SELECT COUNT(*) AS c FROM $_table WHERE rep_id = ? AND status IN ('pending','syncing','failed')",
      [repId],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<CheckIn?> byId(String id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : CheckIn.fromRow(rows.first);
  }
}
