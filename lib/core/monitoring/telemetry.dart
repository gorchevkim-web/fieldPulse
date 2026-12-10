import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// All app events go through here. Sentry receives them when a DSN is configured
/// (SENTRY_DSN in `config/<flavor>.json`); otherwise they are only printed in debug.
///
/// Events required by the brief:
///   checkin_success, checkin_failure, sync_delay
class Telemetry {
  Telemetry({required this.enabled});
  final bool enabled;

  void checkInSuccess({
    required String storeId,
    required double distanceM,
    required bool online,
  }) => _event('checkin_success', {
    'store_id': storeId,
    'distance_m': distanceM.round(),
    'online': online,
  });

  /// reason examples: too_far, mocked_location, no_permission, gps_timeout, rejected_by_server
  void checkInFailure({
    required String reason,
    String? storeId,
    double? distanceM,
  }) => _event('checkin_failure', {
    'reason': reason,
    if (storeId != null) 'store_id': storeId,
    if (distanceM != null && distanceM.isFinite)
      'distance_m': distanceM.round(),
  }, level: SentryLevel.warning);

  /// Time between the rep tapping "Check in" and the server confirming it.
  /// High values = reps are offline a lot, or sync is broken.
  void syncDelay({
    required String checkInId,
    required Duration delay,
    required int attempts,
  }) => _event('sync_delay', {
    'check_in_id': checkInId,
    'delay_seconds': delay.inSeconds,
    'attempts': attempts,
  }, level: delay.inMinutes > 60 ? SentryLevel.warning : SentryLevel.info);

  void error(Object error, StackTrace? stack, {String? context}) {
    if (kDebugMode) debugPrint('[telemetry] ERROR $context: $error');
    if (enabled) {
      Sentry.captureException(
        error,
        stackTrace: stack,
        withScope: (s) => context == null ? null : s.setTag('context', context),
      );
    }
  }

  void _event(
    String name,
    Map<String, Object> data, {
    SentryLevel level = SentryLevel.info,
  }) {
    if (kDebugMode) debugPrint('[telemetry] $name $data');
    if (!enabled) return;
    // Breadcrumb: attached to any later crash so we can see what the rep did before it.
    Sentry.addBreadcrumb(
      Breadcrumb(category: 'event', message: name, data: data, level: level),
    );
    // Event: searchable in Sentry > Issues/Discover by message and tags.
    Sentry.captureMessage(
      name,
      level: level,
      withScope: (scope) {
        scope.setTag('event', name);
        data.forEach((k, v) => scope.setTag(k, '$v'));
      },
    );
  }
}
