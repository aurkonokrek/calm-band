import 'stress_alert.dart';

/// Immutable log of a simulated in-app notification created for an emergency
/// contact during Phase 2.
///
/// Represents an in-app prototype record only; no remote push notification,
/// SMS, or external device delivery occurs.
class SimulatedNotificationRecord {
  const SimulatedNotificationRecord({
    required this.id,
    required this.alertId,
    required this.contactId,
    required this.contactName,
    required this.contactRelationship,
    required this.triggerSource,
    required this.createdAt,
    required this.message,
    this.channelLabel = 'Simulated In-App Only',
  });

  final String id;
  final String alertId;
  final String contactId;
  final String contactName;
  final String contactRelationship;
  final AlertTriggerSource triggerSource;
  final DateTime createdAt;
  final String message;
  final String channelLabel;
}
