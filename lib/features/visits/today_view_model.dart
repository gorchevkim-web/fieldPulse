import 'package:flutter/foundation.dart';

import '../../domain/models/check_in.dart';
import '../app_view_model.dart';

/// State for the Today tab: today's check-ins (from the local DB) and their sync status.
class TodayViewModel extends ChangeNotifier {
  TodayViewModel(this.app) {
    // When a background sync finishes, the app notifies -> reload so "Sent" appears by itself.
    app.addListener(load);
  }
  final AppViewModel app;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    app.removeListener(load);
    super.dispose();
  }

  List<CheckIn> visits = [];
  int unsynced = 0;
  bool syncing = false;

  Future<void> load() async {
    final s = app.session;
    if (s == null) return;
    visits = await app.services.checkIns.today(s.repId);
    unsynced = await app.services.checkIns.unsyncedCount(s.repId);
    if (!_disposed) notifyListeners(); // screen may have closed while loading
  }

  /// Returns how many were sent.
  Future<int> syncNow() async {
    final s = app.session;
    if (s == null) return 0;
    syncing = true;
    notifyListeners();
    try {
      final r = await app.services.checkIns.syncAllNow(s.repId);
      if (r.needsLogin) app.onUnauthorized();
      return r.sent;
    } finally {
      syncing = false;
      await load();
    }
  }

  Future<void> retry(CheckIn c) async {
    final s = app.session;
    if (s == null) return;
    await app.services.checkIns.retry(c.id, s.repId);
    await load();
  }
}
