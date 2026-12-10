import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models/check_in.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/common.dart';
import 'today_view_model.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.vm});
  final TodayViewModel vm;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  @override
  void initState() {
    super.initState();
    widget.vm.load();
  }

  Future<void> _sync() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sent = await widget.vm.syncNow();
    messenger.showSnackBar(SnackBar(content: Text(t.syncDone(sent))));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        return RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        t.unsynced(vm.unsynced),
                        key: const Key('today.unsynced'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('today.sync'),
                        onPressed: vm.syncing ? null : _sync,
                        icon: const Icon(Icons.sync),
                        label: Text(t.syncNow),
                      ),
                    ],
                  ),
                ),
              ),
              if (vm.visits.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(t.noVisitsToday, textAlign: TextAlign.center),
                ),
              for (final c in vm.visits)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.storeName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat.jm(locale).format(c.checkedInAt.toLocal())} · '
                          '${t.metersAway(c.distanceM.round())}',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SyncStatusChip(status: c.status),
                            if (c.status == SyncStatus.failed)
                              TextButton(
                                onPressed: () => vm.retry(c),
                                child: Text(t.retry),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
