import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/repositories/incentive_repository.dart';
import '../../l10n/app_localizations.dart';
import '../app_view_model.dart';
import '../widgets/common.dart';

/// State for the Incentives tab.
class IncentivesViewModel extends ChangeNotifier {
  IncentivesViewModel(this.app);
  final AppViewModel app;

  IncentiveResult? result;
  bool loading = false;
  bool error = false;

  Future<void> load() async {
    loading = true;
    error = false;
    notifyListeners();
    try {
      result = await app.guard(() => app.services.incentives.current());
    } catch (_) {
      error = true;
    }
    loading = false;
    notifyListeners();
  }
}

class IncentivesScreen extends StatefulWidget {
  const IncentivesScreen({super.key, required this.vm});
  final IncentivesViewModel vm;

  @override
  State<IncentivesScreen> createState() => _IncentivesScreenState();
}

class _IncentivesScreenState extends State<IncentivesScreen> {
  @override
  void initState() {
    super.initState();
    widget.vm.load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        final r = vm.result;
        if (r == null) {
          if (vm.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ErrorRetry(message: t.errorGeneric, onRetry: vm.load);
        }
        final p = r.progress;
        final money = NumberFormat.currency(
          locale: locale,
          name: p.currency,
          decimalDigits: 0,
        );
        final percent = (p.progress * 100).round();
        return RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (r.fromCache) OfflineBanner(text: t.offlineSavedData),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t.incentivesTitle} · ${p.month}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        label: t.progressPercent(percent),
                        child: LinearProgressIndicator(
                          value: p.progress,
                          minHeight: 12,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(t.progressPercent(percent)),
                      const SizedBox(height: 16),
                      Text(
                        t.checkInsOfTarget(
                          p.achievedCheckIns,
                          p.targetCheckIns,
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.earned(money.format(p.earnedAmount)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(t.potential(money.format(p.potentialAmount))),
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
