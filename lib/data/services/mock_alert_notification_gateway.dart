import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/simulated_notification_record.dart';
import '../../domain/entities/stress_alert.dart';

/// In-app simulation gateway for Phase 2 emergency contact notifications.
///
/// Filters contacts according to alert-type preferences and logs simulated
/// in-app delivery records only. No remote push, SMS, or external network
/// delivery occurs.
class MockAlertNotificationGateway {
  int _recordSequence = 0;

  /// Filters [contacts] eligible to receive an alert for [triggerSource].
  List<EmergencyContact> filterEligibleContacts({
    required List<EmergencyContact> contacts,
    required AlertTriggerSource triggerSource,
  }) {
    final sorted = [...contacts]
      ..sort((a, b) => a.priorityOrder.compareTo(b.priorityOrder));

    return sorted.where((contact) {
      return switch (triggerSource) {
        AlertTriggerSource.manualSos => contact.canReceiveManualSos,
        AlertTriggerSource.automaticPanicDetection =>
          contact.canReceiveAutomaticPanicAlerts,
        AlertTriggerSource.confirmedStressPrompt =>
          contact.canReceiveConfirmedAlerts,
      };
    }).toList();
  }

  /// Creates simulated in-app notification records for [eligibleContacts].
  List<SimulatedNotificationRecord> simulateInAppDelivery({
    required StressAlert alert,
    required List<EmergencyContact> eligibleContacts,
  }) {
    final now = DateTime.now();
    return eligibleContacts.map((contact) {
      _recordSequence += 1;
      final sourceText = switch (alert.triggerSource) {
        AlertTriggerSource.automaticPanicDetection =>
          'Simulated automatic panic-detection alert',
        AlertTriggerSource.manualSos => 'Simulated manual SOS alert',
        AlertTriggerSource.confirmedStressPrompt =>
          'Simulated wearer-confirmed alert',
      };

      return SimulatedNotificationRecord(
        id: 'sim-notif-${now.microsecondsSinceEpoch}-$_recordSequence',
        alertId: alert.id,
        contactId: contact.id,
        contactName: contact.name,
        contactRelationship: contact.relationship,
        triggerSource: alert.triggerSource,
        createdAt: now,
        message:
            '$sourceText logged in-app for ${contact.name} (${contact.relationship}). No remote device notified.',
      );
    }).toList();
  }
}
