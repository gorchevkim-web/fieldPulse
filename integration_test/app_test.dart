// End-to-end UI test on a real phone/emulator against the running mock API.
//   ./scripts/mock-api.sh                       (terminal 1)
//   adb reverse tcp:4010 tcp:4010
//   flutter test integration_test --flavor dev --dart-define-from-file=config/dev.json
import 'package:fieldpulse/app.dart';
import 'package:fieldpulse/app_services.dart';
import 'package:fieldpulse/core/env/env.dart';
import 'package:fieldpulse/core/location/location_service.dart';
import 'package:fieldpulse/features/app_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login -> check in at a store -> visit appears in Today', (
    tester,
  ) async {
    final services = await AppServices.create(Env.fromDefines());
    await services.auth.logout();
    services.location.mode =
        LocationMode.atStore; // the mock stores are in Dubai
    final app = AppViewModel(services, installedVersion: '1.0.0');
    await app.start();
    await tester.pumpWidget(FieldPulseApp(app: app));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login.email')),
      'rep@fieldpulse.test',
    );
    await tester.enterText(
      find.byKey(const Key('login.password')),
      'secret123',
    );
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final checkIn = find.byKey(const Key('checkin.st-104'));
    await tester.scrollUntilVisible(checkIn, 200);
    await tester.tap(checkIn);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.tap(find.byKey(const Key('tab.today')));
    await tester.pumpAndSettle();
    expect(find.text('Sent'), findsWidgets);
  });
}
