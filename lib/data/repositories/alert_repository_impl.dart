import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/panic_detection_event.dart';
import '../../domain/entities/simulated_notification_record.dart';
import '../../domain/entities/stress_alert.dart';
import '../../domain/repositories/alert_repository.dart';
import '../services/mock_alert_notification_gateway.dart';

/// In-memory Phase 2 alert repository coordinating automatic panic alerts,
/// manual SOS dispatches, and simulated in-app contact notifications.
class AlertRepositoryImpl implements AlertRepository {
  AlertRepositoryImpl({
    required this._notificationGateway,
    this._defaultWearerId = 'wearer-prototype-1',
  });

  static const String _simulationDisclosure =
      'Simulated in-app alert only. No remote notification or emergency dispatch occurred.';

  final MockAlertNotificationGateway _notificationGateway;
  final String _defaultWearerId;
  final List<StressAlert> _alerts = [];
  final List<SimulatedNotificationRecord> _notifications = [];
  int _alertSequence = 0;

  @override
  List<StressAlert> get currentAlerts => List.unmodifiable(_alerts);

  @override
  List<SimulatedNotificationRecord> get currentNotificationRecords =>
      List.unmodifiable(_notifications);

  @override
  StressAlert createAutomaticPanicAlert({
    required PanicDetectionEvent detectionEvent,
    required List<EmergencyContact> contacts,
  }) {
    final eligible = _notificationGateway.filterEligibleContacts(
      contacts: contacts,
      triggerSource: AlertTriggerSource.automaticPanicDetection,
    );

    final now = detectionEvent.detectedAt;
    _alertSequence += 1;
    final alert = StressAlert(
      id: 'sim-alert-$_alertSequence-${now.microsecondsSinceEpoch}',
      wearerId: _defaultWearerId,
      triggerSource: AlertTriggerSource.automaticPanicDetection,
      status: AlertStatus.dispatched,
      createdAt: now,
      requiresConfirmation: false,
      dispatchedAt: now,
      triggerReading: detectionEvent.readingSnapshot,
      note:
          'Automatically created from simulated panic-detection event (${detectionEvent.triggerSummary}).',
      isSimulated: true,
      detectionEventId: detectionEvent.id,
      notifiedContactIds: eligible.map((c) => c.id).toList(),
      simulationNotice: _simulationDisclosure,
    );

    _recordAlertAndNotifications(alert: alert, eligibleContacts: eligible);
    return alert;
  }

  @override
  StressAlert createManualSosAlert({
    required List<EmergencyContact> contacts,
    BiometricReading? latestReading,
    String? note,
  }) {
    final eligible = _notificationGateway.filterEligibleContacts(
      contacts: contacts,
      triggerSource: AlertTriggerSource.manualSos,
    );

    final now = DateTime.now();
    _alertSequence += 1;
    final alert = StressAlert(
      id: 'sim-sos-$_alertSequence-${now.microsecondsSinceEpoch}',
      wearerId: _defaultWearerId,
      triggerSource: AlertTriggerSource.manualSos,
      status: AlertStatus.dispatched,
      createdAt: now,
      requiresConfirmation: false,
      dispatchedAt: now,
      triggerReading: latestReading,
      note: note ?? 'Wearer triggered manual press-and-hold SOS.',
      isSimulated: true,
      notifiedContactIds: eligible.map((c) => c.id).toList(),
      simulationNotice: _simulationDisclosure,
    );

    _recordAlertAndNotifications(alert: alert, eligibleContacts: eligible);
    return alert;
  }

  @override
  StressAlert? acknowledgeAlert({
    required String alertId,
    required String contactId,
  }) {
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index == -1) return null;

    final current = _alerts[index];
    if (current.status == AlertStatus.resolved ||
        current.status == AlertStatus.cancelledByWearer) {
      return current;
    }

    final updated = current.copyWith(
      status: AlertStatus.acknowledgedByContact,
      acknowledgedAt: DateTime.now(),
      acknowledgedByContactId: contactId,
    );
    _alerts[index] = updated;
    return updated;
  }

  @override
  StressAlert? resolveAlert({required String alertId}) {
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index == -1) return null;

    final updated = _alerts[index].copyWith(
      status: AlertStatus.resolved,
    );
    _alerts[index] = updated;
    return updated;
  }

  void _recordAlertAndNotifications({
    required StressAlert alert,
    required List<EmergencyContact> eligibleContacts,
  }) {
    _alerts.insert(0, alert);
    final records = _notificationGateway.simulateInAppDelivery(
      alert: alert,
      eligibleContacts: eligibleContacts,
    );
    _notifications.insertAll(0, records);
  }
}
