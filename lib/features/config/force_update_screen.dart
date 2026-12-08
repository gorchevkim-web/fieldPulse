import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../app_view_model.dart';

/// Shown INSTEAD of the app when installed version < minSupportedVersion.
/// The rep cannot go past it (no back button). Queued check-ins are kept in the DB.
class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key, required this.app});
  final AppViewModel app;

  Future<void> _openStore() async {
    final url = Platform.isIOS
        ? app.config.storeUrlIos
        : app.config.storeUrlAndroid;
    if (url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.system_update,
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      t.updateRequiredTitle,
                      key: const Key('forceUpdate.title'),
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.updateRequiredBody(
                      app.installedVersion,
                      app.config.minSupportedVersion,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.updateUnsyncedNote,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _openStore,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(200, 52),
                    ),
                    child: Text(t.updateNow),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
