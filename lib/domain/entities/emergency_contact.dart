/// Immutable domain model representing a designated emergency contact.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.relationship,
    this.priorityOrder = 1,
    this.isPrimary = false,
    this.canReceiveManualSos = true,
    this.canReceiveConfirmedAlerts = true,
    this.canReceiveAutomaticPanicAlerts = true,
    this.contactUserId,
  }) : assert(priorityOrder >= 1, 'priorityOrder must be at least 1');

  /// Linked authenticated Calm Band user ID (`public.profiles.id`), if any.
  final String? contactUserId;

  /// Unique contact identifier.
  final String id;

  /// Display name of the emergency contact.
  final String name;

  /// Reachable phone number for contact reference / future fallback.
  final String phoneNumber;

  /// Relationship to the wearer (e.g., Parent, Spouse, Caregiver).
  final String relationship;

  /// Notification priority order (`1` = highest priority).
  final int priorityOrder;

  /// Whether this person is the primary emergency contact.
  final bool isPrimary;

  /// Whether this contact receives manual press-and-hold SOS alerts.
  final bool canReceiveManualSos;

  /// Backward-compatible preference flag for wearer-confirmed alert flows.
  final bool canReceiveConfirmedAlerts;

  /// Whether this contact receives automatic panic-detection alerts.
  final bool canReceiveAutomaticPanicAlerts;

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? relationship,
    int? priorityOrder,
    bool? isPrimary,
    bool? canReceiveManualSos,
    bool? canReceiveConfirmedAlerts,
    bool? canReceiveAutomaticPanicAlerts,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      relationship: relationship ?? this.relationship,
      priorityOrder: priorityOrder ?? this.priorityOrder,
      isPrimary: isPrimary ?? this.isPrimary,
      canReceiveManualSos: canReceiveManualSos ?? this.canReceiveManualSos,
      canReceiveConfirmedAlerts:
          canReceiveConfirmedAlerts ?? this.canReceiveConfirmedAlerts,
      canReceiveAutomaticPanicAlerts:
          canReceiveAutomaticPanicAlerts ?? this.canReceiveAutomaticPanicAlerts,
    );
  }
}
