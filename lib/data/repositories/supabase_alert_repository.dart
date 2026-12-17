import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/stress_alert.dart';

/// Supabase-backed repository for `public.stress_alerts` and Realtime sync.
///
/// Emergency Contact acknowledgments and resolutions use the privileged RPCs
/// (`acknowledge_stress_alert`, `resolve_stress_alert`) so contacts cannot
/// modify arbitrary alert columns.
class SupabaseAlertRepository {
  SupabaseAlertRepository(this._client);

  final SupabaseClient _client;

  Future<List<StressAlert>> fetchAlerts() async {
    final rows = await _client
        .from('stress_alerts')
        .select()
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((row) => fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Realtime stream of `stress_alerts` filtered by Supabase RLS for `auth.uid()`.
  Stream<List<StressAlert>> watchAlerts() {
    return _client
        .from('stress_alerts')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(fromMap).toList());
  }

  Future<void> createAlert({
    required String wearerId,
    required StressAlert alert,
    List<String> recipientContactIds = const [],
  }) async {
    await _client
        .from('stress_alerts')
        .insert(toInsertMap(wearerId: wearerId, alert: alert));

    if (recipientContactIds.isNotEmpty) {
      await _client
          .from('alert_recipients')
          .insert(
            recipientContactIds
                .map(
                  (contactId) => {
                    'alert_id': alert.id,
                    'emergency_contact_id': contactId,
                    'notification_status': 'pending',
                  },
                )
                .toList(),
          );
    }
  }

  Future<void> acknowledgeAlert(String alertId) async {
    await _client.rpc(
      'acknowledge_stress_alert',
      params: {'p_alert_id': alertId},
    );
  }

  Future<void> resolveAlert(String alertId) async {
    await _client.rpc('resolve_stress_alert', params: {'p_alert_id': alertId});
  }

  static StressAlert fromMap(Map<String, dynamic> map) {
    final triggerStr = map['trigger_source'] as String?;
    final triggerSource = triggerStr == 'manual_sos'
        ? AlertTriggerSource.manualSos
        : AlertTriggerSource.automaticPanicDetection;

    final statusStr = map['status'] as String?;
    final status = switch (statusStr) {
      'pending_confirmation' => AlertStatus.pendingConfirmation,
      'acknowledged_by_contact' => AlertStatus.acknowledgedByContact,
      'resolved' => AlertStatus.resolved,
      'cancelled_by_wearer' => AlertStatus.cancelledByWearer,
      _ => AlertStatus.dispatched,
    };

    final hr = (map['heart_rate_snapshot_bpm'] as num?)?.toInt();
    final createdAt =
        DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now();

    final requiresConfirmation = map['requires_confirmation'] is bool
        ? map['requires_confirmation'] as bool
        : (status == AlertStatus.pendingConfirmation ||
              triggerSource == AlertTriggerSource.confirmedStressPrompt);

    return StressAlert(
      id: map['id'] as String,
      wearerId: map['wearer_id'] as String,
      triggerSource: triggerSource,
      status: status,
      createdAt: createdAt,
      requiresConfirmation: requiresConfirmation,
      dispatchedAt: DateTime.tryParse(map['dispatched_at'] as String? ?? ''),
      acknowledgedAt: DateTime.tryParse(
        map['acknowledged_at'] as String? ?? '',
      ),
      acknowledgedByContactId: map['acknowledged_by_contact_id'] as String?,
      notifiedContactIds: const [],
      note: map['note'] as String?,
      isSimulated: map['is_simulated'] == true,
      triggerReading: hr != null
          ? BiometricReading(
              timestamp: createdAt,
              heartRateBpm: hr,
              stressScore: 0,
              stressLevel: PhysiologicalStressLevel.elevated,
              isSimulated: map['is_simulated'] == true,
            )
          : null,
    );
  }

  static Map<String, dynamic> toInsertMap({
    required String wearerId,
    required StressAlert alert,
  }) {
    final triggerStr = alert.triggerSource == AlertTriggerSource.manualSos
        ? 'manual_sos'
        : 'automatic_panic_detection';

    final statusStr = switch (alert.status) {
      AlertStatus.pendingConfirmation => 'pending_confirmation',
      AlertStatus.dispatched => 'dispatched',
      AlertStatus.acknowledgedByContact => 'acknowledged_by_contact',
      AlertStatus.resolved => 'resolved',
      AlertStatus.cancelledByWearer => 'cancelled_by_wearer',
    };

    return {
      'id': alert.id,
      'wearer_id': wearerId,
      'trigger_source': triggerStr,
      'status': statusStr,
      'requires_confirmation': alert.requiresConfirmation,
      'heart_rate_snapshot_bpm': alert.triggerReading?.heartRateBpm,
      'note': alert.note,
      'is_simulated': alert.isSimulated,
      'created_at': alert.createdAt.toUtc().toIso8601String(),
      if (alert.dispatchedAt != null)
        'dispatched_at': alert.dispatchedAt!.toUtc().toIso8601String(),
    };
  }
}
