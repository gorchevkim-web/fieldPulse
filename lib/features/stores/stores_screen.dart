import 'package:flutter/material.dart';

import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/models/check_in.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/common.dart';
import 'stores_view_model.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key, required this.vm});
  final StoresViewModel vm;

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  @override
  void initState() {
    super.initState();
    widget.vm.load();
  }

  Future<void> _checkIn(StoreWithDistance item) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await widget.vm.checkIn(item.store);
    if (outcome == null || !mounted) return;

    final String message;
    if (outcome.isSaved) {
      message = outcome.checkIn!.status == SyncStatus.synced
          ? t.checkInSynced
          : t.checkInQueued;
    } else {
      message = switch (outcome.block!) {
        CheckInBlock.tooFar => t.blockTooFar((outcome.distanceM ?? 0).round()),
        CheckInBlock.mockedLocation => t.blockMocked,
        CheckInBlock.alreadyCheckedIn => t.blockAlreadyCheckedIn,
        CheckInBlock.locationOff => t.blockLocationOff,
        CheckInBlock.permissionDenied => t.blockPermissionDenied,
        CheckInBlock.gpsTimeout => t.blockGpsTimeout,
      };
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: outcome.isSaved
            ? null
            : Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        if (vm.loading && vm.stores.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (vm.error && vm.stores.isEmpty) {
          return ErrorRetry(message: t.errorGeneric, onRetry: vm.load);
        }
        return RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (vm.offline) OfflineBanner(text: t.offlineSavedData),
              for (final item in vm.stores)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.store.displayName(lang),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(item.store.address),
                        if (item.distanceM != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.distanceM! < 1000
                                ? t.metersAway(item.distanceM!.round())
                                : t.kmAway(
                                    (item.distanceM! / 1000).toStringAsFixed(1),
                                  ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: AlignmentDirectional
                              .centerEnd, // flips in Arabic (RTL)
                          child: vm.isCheckedIn(item.store)
                              ? _CheckedInButton(
                                  key: Key('checkin.${item.store.id}'),
                                  label: t.checkedIn,
                                  semanticsLabel: t.alreadyCheckedInAt(
                                    item.store.displayName(lang),
                                  ),
                                )
                              : Semantics(
                                  button: true,
                                  label: t.checkInAt(
                                    item.store.displayName(lang),
                                  ),
                                  // excludeSemantics hides the button's own tap action,
                                  // so give TalkBack / VoiceOver the tap here.
                                  onTap: vm.checkingInStoreId == null
                                      ? () => _checkIn(item)
                                      : null,
                                  excludeSemantics: true,
                                  child: FilledButton.icon(
                                    key: Key('checkin.${item.store.id}'),
                                    onPressed: vm.checkingInStoreId == null
                                        ? () => _checkIn(item)
                                        : null,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    icon: vm.checkingInStoreId == item.store.id
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.pin_drop),
                                    label: Text(
                                      vm.checkingInStoreId == item.store.id
                                          ? t.checkingIn
                                          : t.checkIn,
                                    ),
                                  ),
                                ),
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

/// Shown instead of "Check in" when the rep already checked in at this store today.
class _CheckedInButton extends StatelessWidget {
  const _CheckedInButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
  });
  final String label;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    excludeSemantics: true,
    child: FilledButton.tonalIcon(
      onPressed: null,
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      icon: const Icon(Icons.check_circle),
      label: Text(label),
    ),
  );
}
