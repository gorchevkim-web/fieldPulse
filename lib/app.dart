import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/app_view_model.dart';
import 'features/auth/login_screen.dart';
import 'features/config/force_update_screen.dart';
import 'features/home_shell.dart';
import 'l10n/app_localizations.dart';

class FieldPulseApp extends StatelessWidget {
  const FieldPulseApp({super.key, required this.app});
  final AppViewModel app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => MaterialApp(
        title: 'FieldPulse',
        debugShowCheckedModeBanner: false,
        // Language: Arabic locale automatically switches the whole layout to right-to-left.
        locale: app.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF0B6E4F),
          useMaterial3: true,
          // Bigger tap targets for gloves / sunlight / accessibility.
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        // Which screen to show. Order matters: forced update beats everything.
        home: app.updateRequired
            ? ForceUpdateScreen(app: app)
            : app.session == null
            ? LoginScreen(app: app)
            : HomeShell(key: ValueKey(app.session!.repId), app: app),
      ),
    );
  }
}
