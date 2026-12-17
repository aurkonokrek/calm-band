import 'package:flutter_test/flutter_test.dart';

import 'package:calm_band/domain/entities/biometric_reading.dart';
import 'package:calm_band/domain/entities/emergency_contact.dart';
import 'package:calm_band/domain/entities/panic_detection_event.dart';
import 'package:calm_band/domain/entities/stress_alert.dart';
import 'package:calm_band/domain/entities/user_role.dart';

void main() {
  group('UserRole', () {
    test('exposes distinct wearer and emergency contact labels', () {
      expect(UserRole.wearer.label, 'Wearer');
      expect(UserRole.emergencyContact.label, 'Emergency Contact');
    });
  });

  group('BiometricReading', () {
    test('separates physiological elevation from emergency dispatch', () {
      final reading = BiometricReading(
        timestamp: DateTime.utc(2026, 12, 13, 0, 30),
        heartRateBpm: 132,
        hrvMs: 18.5,
        gsrMicrosiemens: 9.2,
        stressScore: 84.0,
        stressLevel: PhysiologicalStressLevel.high,
      );

      expect(reading.isPhysiologicallyElevated, isTrue);
      expect(reading.signalQuality, 1.0);
      expect(reading.isSimulated, isFalse);
    });

    test('supports explicit simulated reading metadata', () {
      final simulated = BiometricReading(
        timestamp: DateTime.utc(2026, 12, 13, 1, 15),
        heartRateBpm: 118,
        stressScore: 68.0,
        stressLevel: PhysiologicalStressLevel.elevated,
        isSimulated: true,
        sourceLabel: 'Simulated ESP32 HR',
      );

      expect(simulated.isSimulated, isTrue);
      expect(simulated.sourceLabel, 'Simulated ESP32 HR');
    });
  });

  group('PanicDetectionEvent', () {
    test('keeps confidenceScore optional and flags simulated events', () {
      final event = PanicDetectionEvent(
        id: 'det-1',
        detectedAt: DateTime.utc(2026, 12, 13, 1, 16),
        triggerSummary: 'Simulated ESP32 possible panic pattern',
        heartRateSnapshotBpm: 136,
        isSimulated: true,
        wasAutoAlertTriggered: true,
      );

      expect(event.confidenceScore, isNull);
      expect(event.isSimulated, isTrue);
      expect(event.wasAutoAlertTriggered, isTrue);
    });
  });

  group('StressAlert', () {
    test('pending confirmation alert is not active for contacts', () {
      final alert = StressAlert(
        id: 'alert-1',
        wearerId: 'wearer-1',
        triggerSource: AlertTriggerSource.confirmedStressPrompt,
        status: AlertStatus.pendingConfirmation,
        createdAt: DateTime.utc(2026, 12, 13, 0, 31),
        requiresConfirmation: true,
        confirmationDeadline: DateTime.utc(2026, 12, 13, 0, 31, 15),
      );

      expect(alert.isActiveForContacts, isFalse);
      expect(alert.requiresConfirmation, isTrue);
    });

    test('dispatched manual SOS alert is active for contacts', () {
      final alert = StressAlert(
        id: 'alert-2',
        wearerId: 'wearer-1',
        triggerSource: AlertTriggerSource.manualSos,
        status: AlertStatus.dispatched,
        createdAt: DateTime.utc(2026, 12, 13, 0, 32),
        requiresConfirmation: false,
        dispatchedAt: DateTime.utc(2026, 12, 13, 0, 32),
      );

      expect(alert.isActiveForContacts, isTrue);
      expect(alert.requiresConfirmation, isFalse);
    });

    test(
      'automatic simulated panic alert is dispatched without confirmation',
      () {
        final alert = StressAlert(
          id: 'alert-3',
          wearerId: 'wearer-1',
          triggerSource: AlertTriggerSource.automaticPanicDetection,
          status: AlertStatus.dispatched,
          createdAt: DateTime.utc(2026, 12, 13, 1, 17),
          requiresConfirmation: false,
          dispatchedAt: DateTime.utc(2026, 12, 13, 1, 17),
          isSimulated: true,
          detectionEventId: 'det-1',
          notifiedContactIds: const ['contact-1'],
          simulationNotice: 'Simulated in-app notification only.',
        );

        expect(alert.isActiveForContacts, isTrue);
        expect(alert.requiresConfirmation, isFalse);
        expect(alert.isSimulated, isTrue);
        expect(alert.notifiedContactIds, ['contact-1']);
      },
    );
  });

  group('EmergencyContact', () {
    test(
      'defaults to receiving manual SOS, confirmed, and automatic alerts',
      () {
        const contact = EmergencyContact(
          id: 'contact-1',
          name: 'Alex Doe',
          phoneNumber: '+15550100',
          relationship: 'Spouse',
          isPrimary: true,
        );

        expect(contact.priorityOrder, 1);
        expect(contact.isPrimary, isTrue);
        expect(contact.canReceiveManualSos, isTrue);
        expect(contact.canReceiveConfirmedAlerts, isTrue);
        expect(contact.canReceiveAutomaticPanicAlerts, isTrue);
      },
    );
  });
}
