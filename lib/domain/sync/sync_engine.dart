import 'dart:math' as math;

import '../../core/monitoring/telemetry.dart';
import '../../data/api/fieldpulse_api.dart';
import '../../data/db/check_in_queue.dart';
import '../models/check_in.dart';

class SyncResult {
  int sent = 0;
  int failed = 0;
  int rejected = 0;
  bool needsLogin = false;

  @override
  String toString() =>
      'SyncResult(sent: $sent, failed: $failed, rejected: $rejected, needsLogin: $needsLogin)';
}

/// Sends queued check-ins to the server.
///
/// Rules (these are what the unit tests check):
///  1. Oldest first.
///  2. Each check-in is sent with its own idempotency key, the SAME key on every retry.
///  3. Network / 5xx error  -> status "failed", retry later with growing wait (backoff).
///  4. 4xx (not 401)        -> status "rejected", never retried (retrying can't fix it).
///  5. 401                  -> stop, put it back to "pending", rep must log in again.
///  6. Two syncs at the same time (button + background) never send the same row twice.
class SyncEngine {
  SyncEngine({
    required this.queue,
    required this.send,
    required this.telemetry,
    DateTime Function()? clock,
  }) : _now = clock ?? (() => DateTime.now().toUtc());

  final CheckInQueue queue;

  /// Sends one check-in, returns the server id. Normally `api.sendCheckIn`.
  final Future<String?> Function(CheckIn) send;
  final Telemetry telemetry;
  final DateTime Function() _now;

  Future<SyncResult>? _running;

  /// Wait before the next retry: 30 s, 1 min, 2 min, 4 min ... max 30 min.
  static Duration backoff(int attempts) {
    final seconds = 30 * math.pow(2, math.max(0, attempts - 1)).toInt();
    return Duration(seconds: math.min(seconds, 30 * 60));
  }

  /// Safe to call as often as you like: if a sync is already running, you get the same one.
  Future<SyncResult> syncNow(String repId) {
    return _running ??= _syncAll(repId).whenComplete(() => _running = null);
  }

  Future<SyncResult> _syncAll(String repId) async {
    final result = SyncResult();
    final due = await queue.dueForSync(repId, _now());

    for (final item in due) {
      // "claim" = change status to syncing only if nobody else did. Prevents double send
      // when the background worker and the app sync at the same moment.
      if (!await queue.claim(item.id)) continue;

      final attempts = item.attempts + 1;
      try {
        final serverId = await send(item);
        final now = _now();
        await queue.markSynced(item.id, serverId: serverId, at: now);
        telemetry.syncDelay(
          checkInId: item.id,
          delay: now.difference(item.checkedInAt),
          attempts: attempts,
        );
        result.sent++;
      } on ApiException catch (e) {
        if (e.kind == ApiErrorKind.unauthorized) {
          await queue.release(item.id); // keep it safe for after login
          result.needsLogin = true;
          break;
        }
        if (e.isRetryable) {
          await queue.markFailed(
            item.id,
            attempts: attempts,
            nextAttemptAt: _now().add(backoff(attempts)),
            error: e.message,
          );
          result.failed++;
          // No network = the next ones will fail too. Stop and save battery.
          if (e.kind == ApiErrorKind.network) break;
        } else {
          await queue.markRejected(
            item.id,
            attempts: attempts,
            error: e.message,
          );
          telemetry.checkInFailure(
            reason: 'rejected_by_server',
            storeId: item.storeId,
          );
          result.rejected++;
        }
      } catch (e, st) {
        // Unknown bug: don't lose the check-in, retry later, and report the crash.
        await queue.markFailed(
          item.id,
          attempts: attempts,
          nextAttemptAt: _now().add(backoff(attempts)),
          error: '$e',
        );
        telemetry.error(e, st, context: 'sync');
        result.failed++;
      }
    }
    return result;
  }
}
