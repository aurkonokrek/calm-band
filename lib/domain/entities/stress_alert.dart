import 'biometric_reading.dart';

/// How an emergency or panic alert was initiated.
enum AlertTriggerSource {
  /// Wearer explicitly activated the manual press-and-hold SOS control.
  manualSos(label: 'Manual SOS'),

  /// Possible panic episode detected by the ESP32/simulation pipeline,
  /// automatically creating an alert without wearer confirmation.
  automaticPanicDetection(label: 'Automatic Panic Detection'),

  /// Legacy/optional wearer-confirmed check-in prompt trigger.
  confirmedStressPrompt(label: 'Confirmed Alert');

  const AlertTriggerSource({required this.label});

  final String label;
}

/// Lifecycle state of an alert from initiation to resolution.
enum AlertStatus {
  /// Waiting on optional confirmation or cancellation before notifying contacts.
  pendingConfirmation(label: 'Pending Confirmation'),

  /// Wearer cancelled an optional confirmation flow; no contacts notified.
  cancelledByWearer(label: 'Cancelled'),

  /// Alert has been created and queued/dispatched (or simulated in-app).
  dispatched(label: 'Dispatched'),

  /// At least one emergency contact acknowledged receiving the alert.
  acknowledgedByContact(label: 'Acknowledged'),

  /// Alert episode has been marked resolved.
  resolved(label: 'Resolved');

  const AlertStatus({required this.label});

  final String label;
}

/// Immutable domain model representing a panic-detection or manual SOS alert.
///
/// Separate from [BiometricReading] and [PanicDetectionEvent] so physiological
/// data, detection logic, and alert delivery remain independently extensible.
class StressAlert {
  const StressAlert({
    required this.id,
    required this.wearerId,
    required this.triggerSource,
    required this.status,
    required this.createdAt,
    required this.requiresConfirmation,
    this.confirmationDeadline,
    this.dispatchedAt,
    this.acknowledgedAt,
    this.acknowledgedByContactId,
    this.triggerReading,
    this.note,
    this.isSimulated = false,
    this.detectionEventId,
    this.notifiedContactIds = const [],
    this.simulationNotice,
  });

  /// Unique alert identifier.
  final String id;

  /// Identifier of the wearer associated with this alert.
  final String wearerId;

  /// Whether the alert came from manual SOS, automatic panic detection, or
  /// an optional confirmation flow.
  final AlertTriggerSource triggerSource;

  /// Current lifecycle state of the alert.
  final AlertStatus status;

  /// Timestamp when the alert workflow started.
  final DateTime createdAt;

  /// Whether the alert waits for wearer confirmation before dispatch.
  ///
  /// `false` for both manual SOS and automatic panic-detection alerts.
  final bool requiresConfirmation;

  /// Optional deadline for a confirmation countdown window.
  final DateTime? confirmationDeadline;

  /// Timestamp when the alert entered [AlertStatus.dispatched].
  final DateTime? dispatchedAt;

  /// Timestamp when an emergency contact acknowledged the alert.
  final DateTime? acknowledgedAt;

  /// Identifier of the emergency contact who acknowledged the alert.
  final String? acknowledgedByContactId;

  /// Optional biometric snapshot captured at alert creation for context only.
  final BiometricReading? triggerReading;

  /// Optional message or context attached to the alert.
  final String? note;

  /// Whether this alert and its delivery were simulated inside the app.
  final bool isSimulated;

  /// Optional identifier of the [PanicDetectionEvent] that created this alert.
  final String? detectionEventId;

  /// Identifiers of emergency contacts targeted by this alert.
  final List<String> notifiedContactIds;

  /// Explicit disclosure when notification delivery is simulated in-app only.
  final String? simulationNotice;

  /// Whether emergency contacts should see this alert as active.
  bool get isActiveForContacts =>
      status == AlertStatus.dispatched ||
      status == AlertStatus.acknowledgedByContact;

  StressAlert copyWith({
    String? id,
    String? wearerId,
    AlertTriggerSource? triggerSource,
    AlertStatus? status,
    DateTime? createdAt,
    bool? requiresConfirmation,
    DateTime? confirmationDeadline,
    DateTime? dispatchedAt,
    DateTime? acknowledgedAt,
    String? acknowledgedByContactId,
    BiometricReading? triggerReading,
    String? note,
    bool? isSimulated,
    String? detectionEventId,
    List<String>? notifiedContactIds,
    String? simulationNotice,
  }) {
    return StressAlert(
      id: id ?? this.id,
      wearerId: wearerId ?? this.wearerId,
      triggerSource: triggerSource ?? this.triggerSource,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      requiresConfirmation: requiresConfirmation ?? this.requiresConfirmation,
      confirmationDeadline: confirmationDeadline ?? this.confirmationDeadline,
      dispatchedAt: dispatchedAt ?? this.dispatchedAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      acknowledgedByContactId:
          acknowledgedByContactId ?? this.acknowledgedByContactId,
      triggerReading: triggerReading ?? this.triggerReading,
      note: note ?? this.note,
      isSimulated: isSimulated ?? this.isSimulated,
      detectionEventId: detectionEventId ?? this.detectionEventId,
      notifiedContactIds: notifiedContactIds ?? this.notifiedContactIds,
      simulationNotice: simulationNotice ?? this.simulationNotice,
    );
  }
}
