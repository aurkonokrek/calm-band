import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wearable_stress_alert/app/app.dart';
import 'package:wearable_stress_alert/app/di/app_providers.dart';

void main() {
  testWidgets('Onboarding skips to role selection and navigates to roles', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: WearableStressAlertApp(),
      ),
    );

    expect(find.text('ESP32 Heart-Rate & Panic Monitoring'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Select Prototype Role'), findsOneWidget);
    expect(find.text('Wearer'), findsOneWidget);
    expect(find.text('Emergency Contact'), findsOneWidget);

    await tester.tap(find.text('Wearer'));
    await tester.pumpAndSettle();

    expect(find.text('Wearer Workspace'), findsOneWidget);

    await tester.tap(find.text('Switch Role'));
    await tester.pumpAndSettle();

    expect(find.text('Emergency Contact Workspace'), findsOneWidget);
  });

  testWidgets('Theme toggle cycles themeModeProvider on RoleSelectionScreen', (
    WidgetTester tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const WearableStressAlertApp(),
      ),
    );

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.system);

    await tester.tap(find.byIcon(Icons.brightness_auto_outlined));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.light);

    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);

    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  testWidgets('Onboarding and RoleSelectionScreen render on small screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: WearableStressAlertApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ESP32 Heart-Rate & Panic Monitoring'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Automatic Alerts & Manual SOS'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('In-App Simulated Prototype Mode'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('Select Prototype Role'), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    testWidgets(
      'Onboarding and RoleSelectionScreen render cleanly at ${size.width.toInt()}x${size.height.toInt()}',
      (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const ProviderScope(
            child: WearableStressAlertApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ESP32 Heart-Rate & Panic Monitoring'), findsOneWidget);
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(find.text('Select Prototype Role'), findsOneWidget);
        expect(find.text('Wearer'), findsOneWidget);
        expect(find.text('Emergency Contact'), findsOneWidget);
      },
    );
  }
}
