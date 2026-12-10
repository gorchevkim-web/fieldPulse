import 'package:fieldpulse/app.dart';
import 'package:fieldpulse/domain/models/app_config.dart';
import 'package:fieldpulse/features/app_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// UI tests: they render the real screens with a fake backend.
void main() {
  Future<({AppViewModel app, FakeApi api})> pumpApp(
    WidgetTester tester, {
    bool loggedIn = true,
    String installedVersion = '1.0.0',
    String locale = 'en',
    double textScale = 1.0,
  }) async {
    final t = await buildTestServices(loggedIn: loggedIn ? testSession : null);
    if (locale != 'en') await t.services.settings.setLanguage(locale);
    final app = AppViewModel(t.services, installedVersion: installedVersion);
    await app.start();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: FieldPulseApp(app: app),
      ),
    );
    await tester.pumpAndSettle();
    return (app: app, api: t.api);
  }

  testWidgets('login: validation, then success opens the stores list', (
    tester,
  ) async {
    await pumpApp(tester, loggedIn: false);

    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login.email')),
      'rep@fieldpulse.test',
    );
    await tester.enterText(find.byKey(const Key('login.password')), 'wrongpw');
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Email or password is wrong'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login.password')),
      'secret123',
    );
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Carrefour MoE'), findsOneWidget);
  });

  testWidgets('check-in at store shows "sent" in Today with sync status', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('checkin.st-101')));
    await tester.pumpAndSettle();
    expect(find.text('Checked in and sent'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab.today')));
    await tester.pumpAndSettle();
    expect(find.text('Carrefour MoE'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('All check-ins sent'), findsOneWidget);
  });

  testWidgets('offline check-in is queued and shows "not sent", then syncs', (
    tester,
  ) async {
    final h = await pumpApp(tester);
    h.api.offline = true;

    await tester.tap(find.byKey(const Key('checkin.st-101')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Saved on phone'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab.today')));
    await tester.pumpAndSettle();
    expect(find.text('Not sent, will retry'), findsOneWidget);
    expect(find.text('1 check-in not sent yet'), findsOneWidget);

    h.api.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Sent'), findsOneWidget);
  });

  testWidgets('kill switch: incentives flag off hides the tab', (tester) async {
    final h = await pumpApp(tester);
    expect(find.byKey(const Key('tab.incentives')), findsOneWidget);

    h.api.config = AppConfig.fromJson({
      'minSupportedVersion': '1.0.0',
      'featureFlags': {'incentives': false, 'todayVisits': true},
    });
    await h.app.refreshConfig();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tab.incentives')), findsNothing);
  });

  testWidgets('forced update: version below minimum blocks the app', (
    tester,
  ) async {
    final h = await pumpApp(tester);
    h.api.config = AppConfig.fromJson({
      'minSupportedVersion': '2.0.0',
      'featureFlags': <String, bool>{},
    });
    await h.app.refreshConfig();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forceUpdate.title')), findsOneWidget);
    expect(find.byKey(const Key('tab.stores')), findsNothing);
  });

  testWidgets('Arabic: text is translated and layout is right-to-left', (
    tester,
  ) async {
    await pumpApp(tester, locale: 'ar');
    expect(find.text('المتاجر'), findsWidgets); // "Stores"
    expect(
      find.text('كارفور مول الإمارات'),
      findsOneWidget,
    ); // Arabic store name
    final dir = Directionality.of(tester.element(find.byType(NavigationBar)));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('incentives tab shows monthly progress', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('tab.incentives')));
    await tester.pumpAndSettle();
    expect(find.text('134 of 220 check-ins'), findsOneWidget);
    expect(find.text('61% of target'), findsOneWidget);
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('accessibility: 200% font size has no overflow ($lang)', (
      tester,
    ) async {
      await pumpApp(tester, textScale: 2.0, locale: lang);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('tab.today')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('tab.incentives')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('accessibility: buttons meet tap-target and label guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
