import 'package:fieldpulse/app.dart';
import 'package:fieldpulse/app_services.dart';
import 'package:fieldpulse/domain/models/app_config.dart';
import 'package:fieldpulse/features/app_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../helpers/fakes.dart';

/// UI tests that walk through the assignment brief point by point.
/// Each test name starts with the part of the brief it proves, e.g. "[Feature 2]".
/// The real screens are rendered; only the backend and GPS are faked.
void main() {
  late AppServices services;
  late FakeApi api;
  late MemorySessionStore sessionStore;
  late CountingLocationService location;

  Future<AppViewModel> pumpApp(
    WidgetTester tester, {
    bool loggedIn = true,
    String installedVersion = '1.0.0',
    String locale = 'en',
    double textScale = 1.0,
    bool freshServices = true,
  }) async {
    if (freshServices) {
      final t = await buildTestServices(
        loggedIn: loggedIn ? testSession : null,
      );
      services = t.services;
      api = t.api;
      sessionStore = t.sessionStore;
      location = t.location;
      if (locale != 'en') await services.settings.setLanguage(locale);
    }
    final app = AppViewModel(services, installedVersion: installedVersion);
    await app.start();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: FieldPulseApp(app: app),
      ),
    );
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    // Long lists build rows lazily: scroll until the text exists.
    if (find.text(text).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// Snackbars queue one after another; clear them so the next message shows at once.
  Future<void> clearMessages(WidgetTester tester) async {
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
        .clearSnackBars();
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('login.email')),
      'rep@fieldpulse.test',
    );
    await tester.enterText(
      find.byKey(const Key('login.password')),
      'secret123',
    );
    await tapKey(tester, 'login.submit');
  }

  AppConfig config({
    String min = '1.0.0',
    bool incentives = true,
    bool todayVisits = true,
  }) => AppConfig.fromJson({
    'minSupportedVersion': min,
    'featureFlags': {'incentives': incentives, 'todayVisits': todayVisits},
  });

  // ---------------------------------------------------------------------------
  group('[Feature 1] Log in and keep the session securely', () {
    testWidgets('password shorter than 6 characters is refused', (
      tester,
    ) async {
      await pumpApp(tester, loggedIn: false);
      await tester.enterText(
        find.byKey(const Key('login.email')),
        'rep@fieldpulse.test',
      );
      await tester.enterText(find.byKey(const Key('login.password')), '123');
      await tapKey(tester, 'login.submit');
      expect(find.text('At least 6 characters'), findsOneWidget);
      expect(sessionStore.session, isNull);
    });

    testWidgets('no internet: clear message, rep stays on login', (
      tester,
    ) async {
      await pumpApp(tester, loggedIn: false);
      api.offline = true;
      await login(tester);
      expect(find.text('No internet. Sign in needs a connection.'), findsOne);
      expect(find.byKey(const Key('tab.stores')), findsNothing);
    });

    testWidgets('session is saved and the app opens logged in after restart', (
      tester,
    ) async {
      await pumpApp(tester, loggedIn: false);
      await login(tester);
      expect(find.byKey(const Key('tab.stores')), findsOneWidget);
      // The token went to the secure session store (Keystore / Keychain on a phone).
      expect(sessionStore.session?.token, 't0k3n');

      // "Restart" the app with the same phone storage: no login screen.
      await pumpApp(tester, freshServices: false);
      expect(find.byKey(const Key('login.submit')), findsNothing);
      expect(find.text('Carrefour MoE'), findsOneWidget);
    });

    testWidgets('sign out removes the token and returns to login', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      expect(find.text('Signed in as Omar Haddad'), findsOneWidget);
      await tapText(tester, 'Sign out');
      expect(find.byKey(const Key('login.submit')), findsOneWidget);
      expect(sessionStore.session, isNull);
    });

    testWidgets('expired token (401) sends the rep back to login with a note', (
      tester,
    ) async {
      await pumpApp(tester);
      api.unauthorized = true;
      await tapKey(tester, 'tab.incentives');
      expect(find.byKey(const Key('login.submit')), findsOneWidget);
      expect(
        find.text('Your session expired. Please sign in again.'),
        findsOneWidget,
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('[Feature 2] Nearby stores, GPS check-in, 200 m rule', () {
    testWidgets('stores are listed nearest first, with distance', (
      tester,
    ) async {
      await pumpApp(tester);
      final near = tester.getTopLeft(find.text('Carrefour MoE')).dy;
      final far = tester.getTopLeft(find.text('Lulu Al Barsha')).dy;
      expect(near, lessThan(far));
      expect(find.text('0 m away'), findsOneWidget);
      expect(find.textContaining('km away'), findsOneWidget);
    });

    testWidgets('check-in saves GPS position, time and a unique key', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'checkin.st-101');
      expect(find.text('Checked in and sent'), findsOneWidget);

      final saved = (await services.checkIns.today('rep-001')).single;
      expect(saved.lat, closeTo(25.1184, 0.001));
      expect(saved.lng, closeTo(55.2006, 0.001));
      expect(
        DateTime.now().toUtc().difference(saved.checkedInAt).inMinutes,
        lessThan(1),
      );
      expect(saved.idempotencyKey, isNotEmpty);

      // The Today tab shows the time and the distance to the store.
      await tapKey(tester, 'tab.today');
      final time = DateFormat.jm('en').format(saved.checkedInAt.toLocal());
      expect(find.text('$time · 30 m away'), findsOneWidget);
    });

    testWidgets('more than 200 m away: check-in is refused and not saved', (
      tester,
    ) async {
      await pumpApp(tester);
      // Settings → Demo location → "Pretend I am 550 m away".
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'loc.far');
      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'checkin.st-101');

      expect(
        find.textContaining('Check-in is allowed within 200 m'),
        findsOneWidget,
      );
      expect(api.sentKeys, isEmpty);
      await clearMessages(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('No visits yet today'), findsOneWidget);
    });

    testWidgets('walking back inside 200 m: check-in is accepted', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'loc.far');
      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);

      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'loc.atStore');
      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'checkin.st-101');
      expect(find.text('Checked in and sent'), findsOneWidget);
    });
    testWidgets('Settings: real GPS shows "Move demo stores to my location"', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      expect(find.byKey(const Key('demo.moveStores')), findsNothing);
      await tapText(tester, 'Real GPS');
      await tapKey(tester, 'demo.moveStores');
      expect(find.text('Demo stores moved to your location.'), findsOneWidget);
    });
    testWidgets('Settings: test crash button says when no Sentry key is set', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'demo.testCrash');
      expect(
        find.text('Crash reporting key (Sentry DSN) is not set in this build.'),
        findsOneWidget,
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('[Feature 3] Offline queue, no duplicates, sync status', () {
    testWidgets('offline: store list still shows the saved stores', (
      tester,
    ) async {
      await pumpApp(tester);
      api.offline = true;
      await tapKey(tester, 'tab.today');
      await tapKey(tester, 'tab.stores'); // reloads the list
      expect(find.text('Offline. Showing saved data.'), findsOneWidget);
      expect(find.text('Carrefour MoE'), findsOneWidget);
    });

    testWidgets('already checked in today: button shows "Checked in", no 2nd', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);

      // The button changes to a disabled "Checked in"; tapping it does nothing.
      final done = find.byKey(const Key('checkin.st-101'));
      expect(
        find.descendant(of: done, matching: find.text('Checked in')),
        findsOneWidget,
      );
      await tester.tap(done, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(api.sentKeys, hasLength(1));

      // Other stores can still be checked in.
      expect(
        find.descendant(
          of: find.byKey(const Key('checkin.st-102')),
          matching: find.text('Check in'),
        ),
        findsOneWidget,
      );

      await tapKey(tester, 'tab.today');
      expect(find.text('Carrefour MoE'), findsOneWidget);
    });

    testWidgets('"Checked in" is remembered after restarting the app', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);
      await pumpApp(tester, freshServices: false);
      expect(
        find.descendant(
          of: find.byKey(const Key('checkin.st-101')),
          matching: find.text('Checked in'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('screen reader: checked-in store is announced as done', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);
      expect(
        find.bySemanticsLabel(
          RegExp('Already checked in today at Carrefour MoE'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('failed retries, then sync: the server gets it exactly once', (
      tester,
    ) async {
      await pumpApp(tester);
      api.offline = true;
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('Not sent, will retry'), findsOneWidget);

      await tapKey(tester, 'today.sync'); // still offline
      await clearMessages(tester);
      expect(find.text('1 check-in not sent yet'), findsOneWidget);

      api.offline = false;
      await tapKey(tester, 'today.sync');
      expect(find.text('1 check-in sent'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);
      expect(find.text('All check-ins sent'), findsOneWidget);

      await clearMessages(tester);
      await tapKey(tester, 'today.sync'); // nothing left
      expect(find.text('Nothing to send'), findsOneWidget);
      expect(api.sentKeys, hasLength(1));
    });

    testWidgets('server rejects: status "Rejected", no endless retry', (
      tester,
    ) async {
      await pumpApp(tester);
      api.rejectCheckIns = true;
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('Rejected by server'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('unsent check-ins survive sign out and are sent after login', (
      tester,
    ) async {
      await pumpApp(tester);
      api.offline = true;
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);

      await tapKey(tester, 'tab.settings');
      await tapText(tester, 'Sign out');
      expect(find.textContaining('are not sent yet'), findsOneWidget);
      await tapText(tester, 'Cancel'); // rep changes their mind
      expect(find.byKey(const Key('login.submit')), findsNothing);
      expect(sessionStore.session, isNotNull);

      await tapText(tester, 'Sign out');
      await tapText(tester, 'Sign out'); // confirm in the dialog
      expect(find.byKey(const Key('login.submit')), findsOneWidget);

      api.offline = false;
      await login(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('Carrefour MoE'), findsOneWidget); // still on the phone
      await tapKey(tester, 'today.sync');
      expect(find.text('Sent'), findsOneWidget);
      expect(api.sentKeys, hasLength(1));
    });
  });

  // ---------------------------------------------------------------------------
  group("[Feature 4] Today's visits and monthly incentives", () {
    testWidgets('Today is empty before the first check-in', (tester) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('No visits yet today'), findsOneWidget);
      expect(find.text('All check-ins sent'), findsOneWidget);
    });

    testWidgets('incentives show progress, earned and possible amount', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.incentives');
      expect(find.textContaining('This month'), findsOneWidget);
      expect(find.text('134 of 220 check-ins'), findsOneWidget);
      expect(find.textContaining('1,340'), findsOneWidget);
      expect(find.textContaining('2,600'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('incentives offline: last saved numbers are shown', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.incentives');
      api.offline = true;
      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'tab.incentives');
      expect(find.text('Offline. Showing saved data.'), findsOneWidget);
      expect(find.text('134 of 220 check-ins'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  group('[Feature 5] English and Arabic, right-to-left', () {
    testWidgets('language switch on the login screen', (tester) async {
      await pumpApp(tester, loggedIn: false);
      await tapText(tester, 'العربية');
      expect(find.text('دخول'), findsOneWidget); // "Sign in"
      final dir = Directionality.of(
        tester.element(find.byKey(const Key('login.submit'))),
      );
      expect(dir, TextDirection.rtl);
    });

    testWidgets('switch to Arabic in Settings, then back to English', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'lang.ar');
      expect(find.text('الإعدادات'), findsWidgets); // "Settings"
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl,
      );

      await tapKey(tester, 'lang.en');
      expect(find.text('Settings'), findsWidgets);
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.ltr,
      );
    });

    testWidgets('chosen language is remembered after restart', (tester) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'lang.ar');
      await pumpApp(tester, freshServices: false);
      expect(find.text('المتاجر'), findsWidgets); // "Stores"
    });

    testWidgets('Arabic check-in: messages and status are in Arabic', (
      tester,
    ) async {
      await pumpApp(tester, locale: 'ar');
      await tapKey(tester, 'checkin.st-101');
      expect(find.text('تم تسجيل الحضور وإرساله'), findsOneWidget);
      await clearMessages(tester);
      await tapKey(tester, 'tab.today');
      expect(find.text('تم الإرسال'), findsOneWidget); // "Sent"
    });

    testWidgets('Arabic: 200 m refusal message is in Arabic', (tester) async {
      await pumpApp(tester, locale: 'ar');
      await tapKey(tester, 'tab.settings');
      await tapKey(tester, 'loc.far');
      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'checkin.st-101');
      expect(find.textContaining('ضمن 200 م'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  group('[Feature 6] App-config: forced update and feature flags', () {
    testWidgets('versions are compared as numbers (1.4.2 < 1.4.10)', (
      tester,
    ) async {
      final app = await pumpApp(tester, installedVersion: '1.4.2');
      api.config = config(min: '1.4.10');
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forceUpdate.title')), findsOneWidget);
    });

    testWidgets('installed version equal to or above minimum is not blocked', (
      tester,
    ) async {
      final app = await pumpApp(tester, installedVersion: '1.4.10');
      api.config = config(min: '1.4.10');
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forceUpdate.title')), findsNothing);
      expect(find.byKey(const Key('tab.stores')), findsOneWidget);
    });

    testWidgets('update screen: versions, button, data kept, no way back', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      api.config = config(min: '2.0.0');
      await app.refreshConfig();
      await tester.pumpAndSettle();

      expect(find.textContaining('This version (1.0.0)'), findsOneWidget);
      expect(find.textContaining('version 2.0.0 or newer'), findsOneWidget);
      expect(find.text('Update now'), findsOneWidget);
      expect(
        find.text(
          'Your saved check-ins are kept and will be sent after the update.',
        ),
        findsOneWidget,
      );
      // Android back button does not leave the screen.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forceUpdate.title')), findsOneWidget);
    });

    testWidgets('forced update is shown even before login', (tester) async {
      final app = await pumpApp(tester, loggedIn: false);
      api.config = config(min: '9.0.0');
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forceUpdate.title')), findsOneWidget);
      expect(find.byKey(const Key('login.submit')), findsNothing);
    });

    testWidgets('lowering the minimum again unblocks the app (rollback)', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      api.config = config(min: '2.0.0');
      await app.refreshConfig();
      await tester.pumpAndSettle();
      api.config = config(min: '1.0.0');
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab.stores')), findsOneWidget);
    });

    testWidgets('config is re-read when the app comes back to the front', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      api.config = config(incentives: false);
      app.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab.incentives')), findsNothing);
    });

    testWidgets('kill switch on the open tab falls back to Stores', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await tapKey(tester, 'tab.incentives');
      api.config = config(incentives: false);
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab.incentives')), findsNothing);
      expect(find.text('Carrefour MoE'), findsOneWidget);
    });

    testWidgets('flag back on: the tab comes back', (tester) async {
      final app = await pumpApp(tester);
      api.config = config(incentives: false);
      await app.refreshConfig();
      await tester.pumpAndSettle();
      api.config = config(incentives: true);
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab.incentives')), findsOneWidget);
    });

    testWidgets("todayVisits flag off hides the Today tab", (tester) async {
      final app = await pumpApp(tester);
      api.config = config(todayVisits: false);
      await app.refreshConfig();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab.today')), findsNothing);
      expect(find.byKey(const Key('tab.incentives')), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  group('[Quality targets] Battery and accessibility', () {
    testWidgets('battery: GPS is asked once per check-in, never in a loop', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapKey(tester, 'tab.today');
      await tapKey(tester, 'tab.incentives');
      expect(location.checkInFixes, 0); // browsing never starts the GPS

      await tapKey(tester, 'tab.stores');
      await tapKey(tester, 'checkin.st-101');
      expect(location.checkInFixes, 1);

      await tester.pump(const Duration(minutes: 5)); // app left open
      expect(location.checkInFixes, 1);
    });

    for (final lang in ['en', 'ar']) {
      testWidgets('200% font: login, settings and update screens fit ($lang)', (
        tester,
      ) async {
        await pumpApp(tester, loggedIn: false, locale: lang, textScale: 2.0);
        expect(tester.takeException(), isNull);

        await pumpApp(tester, locale: lang, textScale: 2.0);
        await tapKey(tester, 'tab.settings');
        expect(tester.takeException(), isNull);

        final app = await pumpApp(
          tester,
          locale: lang,
          textScale: 2.0,
          installedVersion: '0.1.0',
        );
        api.config = config(min: '2.0.0');
        await app.refreshConfig();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('forceUpdate.title')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tap targets and labels on login screen ($lang)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, loggedIn: false, locale: lang);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }

    testWidgets('screen reader: check-in button says which store', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      // Each store card is read as one item: name, address, distance, action.
      final card = find.bySemanticsLabel(RegExp('Check in at Carrefour MoE'));
      expect(card, findsOneWidget);
      expect(
        tester.getSemantics(card),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(
        find.bySemanticsLabel(RegExp('Check in at Lulu Al Barsha')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('screen reader: sync status and progress are read out', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await tapKey(tester, 'checkin.st-101');
      await clearMessages(tester);
      await tapKey(tester, 'tab.today');
      expect(
        find.bySemanticsLabel(RegExp(r'Carrefour MoE[\s\S]*\bSent\b')),
        findsOneWidget,
      );
      await tapKey(tester, 'tab.incentives');
      expect(find.bySemanticsLabel(RegExp('61% of target')), findsWidgets);
      handle.dispose();
    });

    testWidgets('screen reader: login error is announced (live region)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, loggedIn: false);
      await tester.enterText(
        find.byKey(const Key('login.email')),
        'rep@fieldpulse.test',
      );
      await tester.enterText(
        find.byKey(const Key('login.password')),
        'wrongpw',
      );
      await tapKey(tester, 'login.submit');
      expect(
        tester.getSemantics(find.text('Email or password is wrong')),
        isSemantics(isLiveRegion: true),
      );
      handle.dispose();
    });
  });
}
