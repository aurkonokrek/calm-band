import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wearable_stress_alert/app/app.dart';
import 'package:wearable_stress_alert/app/di/app_providers.dart';
import 'package:wearable_stress_alert/features/alerts/presentation/widgets/alert_summary_card.dart';

void main() {
  testWidgets(
    'Wearer elevated HR shows no alert, panic simulation propagates to Contact',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      // Switch to Elevated HR (Non-Panic): must not create an emergency alert.
      await tester.scrollUntilVisible(
        find.text('Elevated HR (Non-Panic)'),
        200,
      );
      await tester.ensureVisible(find.text('Elevated HR (Non-Panic)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elevated HR (Non-Panic)'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Elevated Heart Rate Only (No Panic Alert)'),
        -200,
      );
      expect(
        find.text('Elevated Heart Rate Only (No Panic Alert)'),
        findsOneWidget,
      );

      // Trigger simulated panic detection -> automatically dispatches alert.
      await tester.scrollUntilVisible(
        find.text('Trigger Simulated Panic Detection'),
        200,
      );
      await tester.ensureVisible(
        find.text('Trigger Simulated Panic Detection'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trigger Simulated Panic Detection'));
      await tester.pumpAndSettle();
      // Allow the confirmation SnackBar to dismiss before navigating.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Verify alert appears in Wearer Alerts tab.
      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('Automatic Panic Detection'), findsOneWidget);
      expect(find.text('Dispatched'), findsOneWidget);

      // Switch role to Emergency Contact and acknowledge + resolve via Details.
      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();

      expect(find.text('Emergency Contact Workspace'), findsOneWidget);
      expect(find.text('Automatic Panic Detection'), findsOneWidget);

      await tester.ensureVisible(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Alert Details'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Acknowledge Alert'), 200);
      await tester.tap(find.text('Acknowledge Alert'));
      await tester.pumpAndSettle();
      expect(find.text('Acknowledged'), findsWidgets);

      await tester.tap(find.text('Mark Resolved'));
      await tester.pumpAndSettle();
      expect(find.text('Resolved'), findsOneWidget);

      // Return to Wearer Alerts tab and confirm resolved state persisted.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();
      final resolvedBadge = find.descendant(
        of: find.byType(AlertSummaryCard),
        matching: find.text('Resolved'),
      );
      await tester.scrollUntilVisible(resolvedBadge, 200);
      expect(resolvedBadge, findsOneWidget);
    },
  );

  testWidgets(
    'Manual press-and-hold SOS requires full hold and Wearer can add contact',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Hold for Simulated SOS'),
        200,
      );

      // Brief tap (300ms) must NOT trigger SOS.
      final sosFinder = find.text('Hold for Simulated SOS');
      final gestureShort = await tester.startGesture(
        tester.getCenter(sosFinder),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await gestureShort.up();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('No Simulated Alerts Yet'), findsOneWidget);

      // Full hold (1600ms after tap-down arena resolution) triggers Manual SOS.
      await tester.tap(find.text('Monitor'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Hold for Simulated SOS'),
        200,
      );
      final gestureFull = await tester.startGesture(
        tester.getCenter(find.text('Hold for Simulated SOS')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 1600));
      await gestureFull.up();
      await tester.pumpAndSettle();
      // Let confirmation SnackBar dismiss so it does not obscure filter actions.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();
      final manualSosBadge = find.descendant(
        of: find.byType(AlertSummaryCard),
        matching: find.text('Manual SOS'),
      );
      await tester.scrollUntilVisible(manualSosBadge, 200);
      expect(manualSosBadge, findsOneWidget);

      // Add a new contact in Contacts tab.
      await tester.tap(find.text('Contacts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Elena Brooks',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone Number'),
        '+1 555 0109',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Relationship (e.g., Spouse, Parent)',
        ),
        'Friend',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Add'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Elena Brooks'), 200);
      expect(find.text('Elena Brooks'), findsOneWidget);
    },
  );

  testWidgets(
    'Wearer and Contact workspaces render cleanly on compact screens (360x640)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();
      expect(find.text('Wearer Workspace'), findsOneWidget);

      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();
      expect(find.text('Emergency Contact Workspace'), findsOneWidget);
      await tester.tap(find.text('Wearer Status'));
      await tester.pumpAndSettle();
      expect(find.text('Linked Wearer (Prototype)'), findsOneWidget);
    },
  );

  testWidgets(
    'Wearer Alerts tab filters work across all 6 filter options',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      // Trigger one Automatic Panic alert.
      await tester.scrollUntilVisible(
        find.text('Trigger Simulated Panic Detection'),
        200,
      );
      await tester.ensureVisible(
        find.text('Trigger Simulated Panic Detection'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trigger Simulated Panic Detection'));
      await tester.pumpAndSettle();

      // Trigger one Manual SOS alert.
      await tester.scrollUntilVisible(
        find.text('Hold for Simulated SOS'),
        -200,
      );
      await tester.ensureVisible(find.text('Hold for Simulated SOS'));
      await tester.pumpAndSettle();
      final gestureFull = await tester.startGesture(
        tester.getCenter(find.text('Hold for Simulated SOS')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 1600));
      await gestureFull.up();
      await tester.pumpAndSettle();
      // Let confirmation SnackBar dismiss so it does not obscure filter actions.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Open Wearer Alerts tab.
      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();

      // All shows both.
      await tester.scrollUntilVisible(
        find.text('Automatic Panic Detection'),
        200,
      );
      expect(find.text('Automatic Panic Detection'), findsOneWidget);
      expect(find.text('Manual SOS'), findsWidgets);

      // Automatic Panic filter hides Manual SOS.
      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'Automatic Panic'),
        -200,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Automatic Panic'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Automatic Panic Detection'),
        200,
      );
      expect(find.text('Automatic Panic Detection'), findsOneWidget);
      expect(find.text('No Automatic Panic Alerts'), findsNothing);

      // Manual SOS filter hides Automatic Panic Detection.
      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'Manual SOS'),
        -200,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Manual SOS'));
      await tester.pumpAndSettle();
      expect(find.text('Automatic Panic Detection'), findsNothing);

      // Active filter shows dispatched alerts.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Active'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Automatic Panic Detection'),
        200,
      );
      expect(find.text('Automatic Panic Detection'), findsOneWidget);

      // Acknowledged and Resolved show empty filter state initially.
      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'Acknowledged'),
        -200,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Acknowledged'));
      await tester.pumpAndSettle();
      expect(find.text('No Acknowledged Alerts'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Resolved'));
      await tester.pumpAndSettle();
      expect(find.text('No Resolved Alerts'), findsOneWidget);

      // Show All Alerts resets filter back to All.
      await tester.scrollUntilVisible(find.text('Show All Alerts'), 200);
      await tester.ensureVisible(find.text('Show All Alerts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show All Alerts'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Automatic Panic Detection'),
        200,
      );
      expect(find.text('Automatic Panic Detection'), findsOneWidget);
    },
  );

  testWidgets(
    'Emergency Contact displays disclaimer, unavailable metrics, and wide layout',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Trigger Simulated Panic Detection'),
        200,
      );
      await tester.ensureVisible(
        find.text('Trigger Simulated Panic Detection'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trigger Simulated Panic Detection'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();

      // Open Alert Details and verify emergency-services disclaimer.
      await tester.ensureVisible(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('does not contact emergency services'),
        findsOneWidget,
      );

      // Return and check Wearer Status unavailable metrics.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer Status'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Sensor & Context Availability'),
        200,
      );
      expect(find.text('Sensor & Context Availability'), findsOneWidget);
      expect(find.text('Unavailable'), findsNWidgets(4));
    },
  );

  testWidgets(
    'Wearer Monitor renders cleanly on 320x568 without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
          child: const WearableStressAlertApp(),
        ),
      );

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wearer'));
      await tester.pumpAndSettle();

      expect(find.text('BPM'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hold for Simulated SOS'),
        200,
      );
      expect(find.text('Hold for Simulated SOS'), findsOneWidget);
    },
  );
}
