import 'package:fieldpulse/app.dart';
import 'package:fieldpulse/features/app_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Screenshot tests for English (LTR) and Arabic (RTL) layouts.
/// The reference PNGs are in test/golden/goldens/. If a layout changes on purpose:
///   flutter test --update-goldens test/golden
/// Note: Flutter tests use a box font ("Ahem"), so text shows as boxes. That is normal:
/// the test checks LAYOUT (position, direction, overflow), not the font.
void main() {
  const phone = Size(390, 844);

  for (final lang in ['en', 'ar']) {
    for (final tab in ['stores', 'today', 'incentives']) {
      testWidgets('screenshot $tab ($lang)', (tester) async {
        tester.view.physicalSize = phone * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        // Fixed time (10:00 today) so the check-in time on Today never changes.
        final n = DateTime.now();
        final t = await buildTestServices(
          loggedIn: testSession,
          clock: () => DateTime(n.year, n.month, n.day, 10),
        );
        await t.services.settings.setLanguage(lang);
        // One check-in so the Today screen has content.
        await t.services.checkIns.checkIn(
          repId: 'rep-001',
          store: testStores.first,
        );
        final app = AppViewModel(t.services, installedVersion: '1.0.0');
        await app.start();

        await tester.pumpWidget(FieldPulseApp(app: app));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('tab.$tab')));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${tab}_$lang.png'),
        );
      });
    }
  }
}
