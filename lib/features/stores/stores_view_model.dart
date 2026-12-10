import 'package:flutter/foundation.dart';

import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/models/store.dart';
import '../app_view_model.dart';

/// State for the Stores tab: list of nearby stores + check-in action.
class StoresViewModel extends ChangeNotifier {
  StoresViewModel(this.app, {required this.onCheckedIn});

  final AppViewModel app;
  final VoidCallback onCheckedIn; // tells the Today tab to reload

  List<StoreWithDistance> stores = [];
  bool loading = false;
  bool offline = false;
  bool error = false;
  String? checkingInStoreId; // shows a spinner on that store's button

  /// Stores already checked in today: their button shows "Checked in" and is off.
  Set<String> checkedInToday = {};

  bool isCheckedIn(Store s) => checkedInToday.contains(s.id);

  Future<void> _loadCheckedIn() async {
    final s = app.session;
    if (s == null) return;
    checkedInToday = await app.services.checkIns.checkedInStoreIdsToday(
      s.repId,
    );
  }

  Future<void> load() async {
    loading = true;
    error = false;
    notifyListeners();
    try {
      final r = await app.guard(() => app.services.stores.nearby());
      stores = r.stores;
      offline = r.fromCache;
      await _loadCheckedIn();
    } catch (_) {
      error = true;
    }
    loading = false;
    notifyListeners();
  }

  Future<CheckInOutcome?> checkIn(Store store) async {
    final session = app.session;
    if (session == null || checkingInStoreId != null) {
      return null; // ignore double taps
    }
    checkingInStoreId = store.id;
    notifyListeners();
    try {
      final outcome = await app.services.checkIns.checkIn(
        repId: session.repId,
        store: store,
      );
      if (outcome.isSaved) onCheckedIn();
      await _loadCheckedIn();
      return outcome;
    } finally {
      checkingInStoreId = null;
      notifyListeners();
    }
  }
}
