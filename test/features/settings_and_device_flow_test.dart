import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:calm_band/app/app.dart';
import 'package:calm_band/app/di/app_providers.dart';

void main() {
  testWidgets(
    'Wearer Settings, Device Management, and Simulated Pairing flows work',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const CalmBandApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      // Open Wearer Settings from AppBar.
      await tester.tap(find.byTooltip('Wearer Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Wearer Settings'), findsOneWidget);

      // Theme segmented button updates themeModeProvider.
      await tester.scrollUntilVisible(find.text('Dark'), 200);
      await tester.ensureVisible(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      // Navigate to Device Management.
      await tester.scrollUntilVisible(find.text('Device Management'), -200);
      await tester.ensureVisible(find.text('Device Management'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Device Management'));
      await tester.pumpAndSettle();
      expect(find.text('Device Management'), findsOneWidget);
      expect(find.text('SIM-ESP32-01'), findsOneWidget);

      // Disconnect and Reconnect.
      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('No device connected'), findsOneWidget);

      await tester.tap(find.text('Reconnect'));
      await tester.pumpAndSettle();
      expect(find.text('ESP32 PanicMonitor (Simulated)'), findsWidgets);

      // Open Simulated Device Pairing -> test failure & retry -> success.
      await tester.tap(find.text('Pair Device'));
      await tester.pumpAndSettle();
      expect(find.text('Connect Your Wearable'), findsWidgets);

      await tester.scrollUntilVisible(find.text('Start Simulated Scan'), 200);
      await tester.tap(find.text('Start Simulated Scan'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.text('Discovered Simulated Devices'), findsOneWidget);

      // Trigger simulated failure and retry.
      await tester.scrollUntilVisible(
        find.text('Unresponsive Test Unit (Simulate Error)'),
        200,
      );
      await tester.tap(find.text('Unresponsive Test Unit (Simulate Error)'));
      await tester.pump(const Duration(milliseconds: 750));
      await tester.pumpAndSettle();
      expect(find.text('Simulated Connection Failed'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Retry Scan'), 200);
      await tester.tap(find.text('Retry Scan'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('ESP32-S3 Wellness Band (Simulated)'),
        200,
      );
      await tester.tap(find.text('ESP32-S3 Wellness Band (Simulated)'));
      await tester.pump(const Duration(milliseconds: 750));
      await tester.pumpAndSettle();
      expect(find.text('Simulated Device Paired'), findsOneWidget);
    },
  );

  testWidgets(
    'Contact Settings opens from Emergency Contact workspace and updates preferences',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const CalmBandApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Emergency Contact'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Contact Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Contact Settings'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Default to Active Alerts Only'),
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Default to Active Alerts Only'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      final activeChip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'Active Only'),
      );
      expect(activeChip.selected, isTrue);
    },
  );
}
