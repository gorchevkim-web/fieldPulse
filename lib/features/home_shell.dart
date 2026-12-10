import 'package:flutter/material.dart';

import '../domain/models/app_config.dart';
import '../l10n/app_localizations.dart';
import 'app_view_model.dart';
import 'incentives/incentives_screen.dart';
import 'settings/settings_screen.dart';
import 'stores/stores_screen.dart';
import 'stores/stores_view_model.dart';
import 'visits/today_screen.dart';
import 'visits/today_view_model.dart';

/// Bottom navigation. Tabs whose feature flag is OFF are simply not shown
/// (that is the "kill switch": turn a flag off in /app-config and the tab disappears).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.app});
  final AppViewModel app;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final today = TodayViewModel(widget.app);
  late final stores = StoresViewModel(widget.app, onCheckedIn: today.load);
  late final incentives = IncentivesViewModel(widget.app);
  String _current = 'stores';

  @override
  void dispose() {
    today.dispose();
    stores.dispose();
    incentives.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final app = widget.app;

    final tabs = <_Tab>[
      _Tab('stores', t.tabStores, Icons.store, () => StoresScreen(vm: stores)),
      if (app.isEnabled(AppConfig.flagTodayVisits))
        _Tab('today', t.tabToday, Icons.today, () => TodayScreen(vm: today)),
      if (app.isEnabled(AppConfig.flagIncentives))
        _Tab(
          'incentives',
          t.tabIncentives,
          Icons.emoji_events,
          () => IncentivesScreen(vm: incentives),
        ),
      _Tab(
        'settings',
        t.tabSettings,
        Icons.settings,
        () => SettingsScreen(app: app),
      ),
    ];

    // If the open tab was just switched off remotely, fall back to the first tab.
    var index = tabs.indexWhere((tab) => tab.id == _current);
    if (index < 0) index = 0;

    return Scaffold(
      appBar: AppBar(title: Text(tabs[index].label)),
      body: tabs[index].build(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _current = tabs[i].id),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              key: Key('tab.${tab.id}'),
              icon: Icon(tab.icon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

class _Tab {
  _Tab(this.id, this.label, this.icon, this.build);
  final String id;
  final String label;
  final IconData icon;
  final Widget Function() build;
}
