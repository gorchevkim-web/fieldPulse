import 'package:flutter/material.dart';

import '../../core/location/location_service.dart';
import '../../l10n/app_localizations.dart';
import '../app_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.app});
  final AppViewModel app;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _logout() async {
    final t = AppLocalizations.of(context);
    final app = widget.app;
    final count = await app.services.checkIns.unsyncedCount(app.session!.repId);
    if (count > 0 && mounted) {
      // Warn, but data is never deleted on logout.
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(t.logoutUnsyncedWarning(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(t.logout),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await app.logout();
  }

  Future<void> _moveDemoStores() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await widget.app.services.stores.resetDemoPlacement();
    messenger.showSnackBar(SnackBar(content: Text(t.demoStoresMoved)));
  }

  /// Demo of crash reporting: throws a real, unhandled error. Sentry reports it
  /// as a crash (the app itself keeps running: Flutter survives Dart errors).
  void _testCrash() {
    final t = AppLocalizations.of(context);
    final hasKey = widget.app.services.env.sentryDsn.isNotEmpty;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(hasKey ? t.testCrashSent : t.crashKeyMissing)),
    );
    if (hasKey) {
      Future<void>.microtask(
        () => throw StateError('FieldPulse test crash (Settings button)'),
      );
    }
  }

  Future<void> _setMode(LocationMode m) async {
    widget.app.services.location.mode = m;
    await widget.app.services.settings.setLocationMode(m);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final app = widget.app;
    final services = app.services;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(t.signedInAs(app.session?.repName ?? '')),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.language,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                RadioGroup<String>(
                  groupValue: app.locale.languageCode,
                  onChanged: (v) => app.setLanguage(v!),
                  child: Column(
                    children: [
                      RadioListTile(
                        key: const Key('lang.en'),
                        value: 'en',
                        title: Text(t.english),
                      ),
                      RadioListTile(
                        key: const Key('lang.ar'),
                        value: 'ar',
                        title: Text(t.arabic),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Demo helper: only exists in dev and staging builds, never in prod.
        if (services.env.allowLocationOverride)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.demoLocation,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  RadioGroup<LocationMode>(
                    groupValue: services.location.mode,
                    onChanged: (m) => _setMode(m!),
                    child: Column(
                      children: [
                        RadioListTile(
                          value: LocationMode.realGps,
                          title: Text(t.locationRealGps),
                        ),
                        RadioListTile(
                          key: const Key('loc.atStore'),
                          value: LocationMode.atStore,
                          title: Text(t.locationAtStore),
                        ),
                        RadioListTile(
                          key: const Key('loc.far'),
                          value: LocationMode.farFromStore,
                          title: Text(t.locationFarAway),
                        ),
                      ],
                    ),
                  ),
                  if (services.location.mode == LocationMode.realGps) ...[
                    const SizedBox(height: 8),
                    Text(
                      t.demoStoresHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('demo.moveStores'),
                      onPressed: _moveDemoStores,
                      icon: const Icon(Icons.my_location),
                      label: Text(t.demoStoresHere),
                    ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('demo.testCrash'),
                    onPressed: _testCrash,
                    icon: const Icon(Icons.bug_report),
                    label: Text(t.testCrash),
                  ),
                ],
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.appVersion(app.installedVersion, services.env.flavor.name),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: Text(t.logout),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
