import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/env/env.dart';
import '../../core/monitoring/telemetry.dart';
import '../../core/storage/secure_session_store.dart';
import '../../domain/sync/sync_engine.dart';
import '../api/fieldpulse_api.dart';
import '../db/app_database.dart';
import '../db/check_in_queue.dart';

/// Background sync with WorkManager (Android) / BGTaskScheduler (iOS).
///
///  * One-off task "sync-now": scheduled after an offline check-in, runs as soon as the
///    phone has network (even if the app is closed).
///  * Periodic task "sync-periodic": every 15 min (OS minimum) as a safety net.
class BackgroundSync {
  static const oneOffName = 'fieldpulse.sync.oneoff';
  static const periodicName = 'fieldpulse.sync.periodic';
  static const taskName = 'syncCheckIns';

  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      periodicName,
      taskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  /// Called after a check-in could not be sent right away.
  static Future<void> scheduleOneOff() => Workmanager().registerOneOffTask(
    oneOffName,
    taskName,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.keep, // never stack duplicates
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 30),
  );
}

/// Runs in a separate background isolate, so it builds its own small set of objects.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    final env = Env.fromDefines();
    final sessionStore = SecureSessionStore();
    final session = await sessionStore.read();
    if (session == null) return true; // not logged in: nothing to do, keep data

    final db = await AppDatabase.open();
    try {
      final api = FieldPulseApi(
        baseUrl: env.apiBaseUrl,
        certPins: env.certPins,
        tokenProvider: () async => session.token,
      );
      final engine = SyncEngine(
        queue: CheckInQueue(db),
        send: api.sendCheckIn,
        telemetry: Telemetry(enabled: false),
      );
      final result = await engine.syncNow(session.repId);
      // false = "please retry later" -> WorkManager applies its backoff.
      return result.failed == 0;
    } catch (_) {
      return false;
    } finally {
      await db.close();
    }
  });
}
