import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../app_services.dart';
import '../core/version/version.dart';
import '../data/api/fieldpulse_api.dart';
import '../domain/models/app_config.dart';
import '../domain/models/session.dart';

/// App-wide state: who is logged in, language, remote config, forced update.
/// Screens listen to it with ListenableBuilder (built into Flutter, no extra package).
class AppViewModel extends ChangeNotifier with WidgetsBindingObserver {
  AppViewModel(
    this.services, {
    required this.installedVersion,
    Stream<List<ConnectivityResult>>? connectivity,
  }) : _connectivity = connectivity;

  final AppServices services;
  final String installedVersion;
  final Stream<List<ConnectivityResult>>? _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _netSub;

  Session? session;
  Locale locale = const Locale('en');
  AppConfig config = AppConfig.fallback;
  bool sessionExpired = false;

  /// True when installed version < minSupportedVersion from /app-config.
  bool get updateRequired =>
      isBelowMinimum(installedVersion, config.minSupportedVersion);

  bool isEnabled(String flag) => config.isEnabled(flag);

  /// Everything here is LOCAL (secure storage + SQLite), so the first screen shows fast.
  /// Network work (config refresh, sync) happens after, without blocking.
  Future<void> start() async {
    session = await services.auth.restore();
    final lang = await services.settings.language();
    if (lang != null) locale = Locale(lang);
    config = await services.config.cached();
    notifyListeners();

    WidgetsBinding.instance.addObserver(this);
    _netSub = _connectivity?.listen((results) {
      if (!results.contains(ConnectivityResult.none)) syncInBackground();
    });
    unawaited(refreshConfig());
    syncInBackground();
  }

  Future<void> refreshConfig() async {
    final fresh = await services.config.refresh();
    if (fresh != null) {
      config = fresh;
      notifyListeners();
    }
  }

  /// Sends queued check-ins without blocking the UI.
  void syncInBackground() {
    final s = session;
    if (s == null) return;
    unawaited(
      services.checkIns
          .syncNow(s.repId)
          .then((r) {
            if (r.needsLogin) {
              onUnauthorized();
            } else if (r.sent > 0) {
              notifyListeners(); // lets the Today tab refresh its statuses
            }
          })
          .catchError((_) {}),
    );
  }

  /// App comes back to the foreground: re-read config (kill switch / forced update) and sync.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshConfig());
      syncInBackground();
    }
  }

  Future<void> login(String email, String password) async {
    session = await services.auth.login(email, password);
    sessionExpired = false;
    notifyListeners();
    syncInBackground(); // send anything queued before the session expired
  }

  Future<void> logout() async {
    await services.auth.logout();
    session = null;
    notifyListeners();
  }

  /// Any API call answered 401: token expired. Back to login; queued data is kept.
  void onUnauthorized() {
    if (session == null) return;
    sessionExpired = true;
    unawaited(logout());
  }

  /// Helper for screens: run an API call and handle 401 in one place.
  Future<T> guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) onUnauthorized();
      rethrow;
    }
  }

  Future<void> setLanguage(String code) async {
    locale = Locale(code);
    notifyListeners();
    await services.settings.setLanguage(code);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _netSub?.cancel();
    super.dispose();
  }
}
