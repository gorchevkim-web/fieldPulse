import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'app_services.dart';
import 'core/env/env.dart';
import 'data/sync/background_sync.dart';
import 'features/app_view_model.dart';

/// One entry point for all flavours. The flavour's settings come from
///   flutter run --flavor dev --dart-define-from-file=config/dev.json
/// (scripts/run.sh does this for you).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = Env.fromDefines();
  final info = await PackageInfo.fromPlatform();

  Future<void> startApp() async {
    final services = await AppServices.create(env);
    final app = AppViewModel(
      services,
      installedVersion: info.version,
      connectivity: Connectivity().onConnectivityChanged,
    );
    await app.start(); // local reads only: fast
    runApp(FieldPulseApp(app: app));
    // Background sync registration after the first frame: keeps cold start fast.
    unawaited(
      BackgroundSync.init().catchError((Object e, StackTrace st) {
        services.telemetry.error(e, st, context: 'workmanager_init');
      }),
    );
  }

  if (env.sentryDsn.isEmpty) {
    await startApp(); // no crash reporting configured (e.g. local dev)
    return;
  }

  // Crash reporting. Catches Flutter errors, Dart errors and native (Android/iOS) crashes.
  await SentryFlutter.init((options) {
    options.dsn = env.sentryDsn;
    options.environment =
        env.flavor.name; // dev / staging / prod in the Sentry UI
    options.release = 'fieldpulse@${info.version}+${info.buildNumber}';
    options.dist = info.buildNumber;
    options.tracesSampleRate = env.isProd
        ? 0.1
        : 1.0; // performance (cold start)
    options.sendDefaultPii = false; // no personal data
  }, appRunner: startApp);
}
