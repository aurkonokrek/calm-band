import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wearable_stress_alert/app/di/app_providers.dart';
import 'package:wearable_stress_alert/domain/entities/stress_alert.dart';
import 'package:wearable_stress_alert/domain/entities/wearable_status.dart';

void main() {
  group('Simulated panic detection & shared alert propagation', () {
    test(
      'elevated heart rate alone does not emit panic events or emergency alerts',
      () async {
        final container = ProviderContainer(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        container.read(wearableStateProvider);
        container
            .read(wearableStateProvider.notifier)
            .setScenario(WearableSimulationScenario.elevatedNonPanic);

        await Future<void>.delayed(Duration.zero);

        final wearable = container.read(wearableStateProvider);
        final alertFeed = container.read(alertsProvider);

        expect(wearable.latestReading.heartRateBpm, greaterThanOrEqualTo(118));
        expect(wearable.latestReading.isPhysiologicallyElevated, isTrue);
        expect(wearable.latestDetectionEvent, isNull);
        expect(alertFeed.alerts, isEmpty);
        expect(alertFeed.notifications, isEmpty);
      },
    );

    test(
      'simulated panic detection automatically creates dispatched alert without confirmation',
      () async {
        final container = ProviderContainer(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        container.read(wearableStateProvider);
        final event = container
            .read(wearableStateProvider.notifier)
            .triggerSimulatedPanicDetection();

        await Future<void>.delayed(Duration.zero);

        final alertFeed = container.read(alertsProvider);
        expect(event.isSimulated, isTrue);
        expect(event.confidenceScore, isNull);
        expect(alertFeed.alerts, hasLength(1));

        final alert = alertFeed.alerts.first;
        expect(
          alert.triggerSource,
          AlertTriggerSource.automaticPanicDetection,
        );
        expect(alert.status, AlertStatus.dispatched);
        expect(alert.requiresConfirmation, isFalse);
        expect(alert.isSimulated, isTrue);
        expect(alert.detectionEventId, event.id);
        expect(alert.notifiedContactIds, ['contact-1', 'contact-2']);
        expect(alertFeed.notifications, hasLength(2));
      },
    );

    test(
      'respects per-contact preferences for automatic panic vs manual SOS',
      () async {
        final container = ProviderContainer(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        container.read(wearableStateProvider);
        container
            .read(emergencyContactsProvider.notifier)
            .toggleAutomaticPanicPreference('contact-2', false);

        container
            .read(wearableStateProvider.notifier)
            .triggerSimulatedPanicDetection();
        await Future<void>.delayed(Duration.zero);

        container.read(alertsProvider.notifier).triggerManualSos();

        final alerts = container.read(alertsProvider).alerts;
        expect(alerts, hasLength(2));

        final sosAlert = alerts[0];
        final autoAlert = alerts[1];

        expect(sosAlert.triggerSource, AlertTriggerSource.manualSos);
        expect(sosAlert.notifiedContactIds, ['contact-1', 'contact-2']);

        expect(
          autoAlert.triggerSource,
          AlertTriggerSource.automaticPanicDetection,
        );
        expect(autoAlert.notifiedContactIds, ['contact-1']);
      },
    );

    test(
      'emergency contact can acknowledge and resolve simulated alerts',
      () async {
        final container = ProviderContainer(
          overrides: [
            enablePeriodicSimulationProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        container.read(wearableStateProvider);
        container
            .read(wearableStateProvider.notifier)
            .triggerSimulatedPanicDetection();
        await Future<void>.delayed(Duration.zero);

        final alertId = container.read(alertsProvider).alerts.first.id;
        container.read(alertsProvider.notifier).acknowledgeAlert(
          alertId: alertId,
          contactId: 'contact-1',
        );

        var updated = container.read(alertsProvider).alerts.first;
        expect(updated.status, AlertStatus.acknowledgedByContact);
        expect(updated.acknowledgedByContactId, 'contact-1');
        expect(updated.isActiveForContacts, isTrue);

        container.read(alertsProvider.notifier).resolveAlert(alertId);
        updated = container.read(alertsProvider).alerts.first;
        expect(updated.status, AlertStatus.resolved);
        expect(updated.isActiveForContacts, isFalse);
      },
    );
  });
}
