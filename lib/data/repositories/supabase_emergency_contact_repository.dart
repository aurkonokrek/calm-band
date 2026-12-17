import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/emergency_contact.dart';

/// Supabase-backed repository for Wearer emergency contacts (`public.emergency_contacts`).
///
/// Used when Supabase is configured and an authenticated session is active;
/// otherwise the app falls back to [EmergencyContactRepositoryImpl].
class SupabaseEmergencyContactRepository {
  SupabaseEmergencyContactRepository(this._client);

  final SupabaseClient _client;

  Future<List<EmergencyContact>> fetchContacts(String wearerId) async {
    final rows = await _client
        .from('emergency_contacts')
        .select()
        .eq('wearer_id', wearerId)
        .order('priority_order', ascending: true);

    return (rows as List<dynamic>)
        .map((row) => fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertContact({
    required String wearerId,
    required EmergencyContact contact,
  }) async {
    await _client
        .from('emergency_contacts')
        .upsert(toMap(wearerId: wearerId, contact: contact));
  }

  Future<void> deleteContact(String contactId) async {
    await _client.from('emergency_contacts').delete().eq('id', contactId);
  }

  static EmergencyContact fromMap(Map<String, dynamic> map) {
    return EmergencyContact(
      id: map['id'] as String,
      name: map['name'] as String,
      phoneNumber: (map['phone'] as String?) ?? '',
      relationship: (map['relationship'] as String?) ?? 'Connected Account',
      priorityOrder: (map['priority_order'] as num?)?.toInt() ?? 1,
      isPrimary: map['is_primary'] == true,
      canReceiveAutomaticPanicAlerts:
          map['can_receive_automatic_panic'] != false,
      canReceiveManualSos: map['can_receive_manual_sos'] != false,
      contactUserId: map['contact_user_id'] as String?,
    );
  }

  static Map<String, dynamic> toMap({
    required String wearerId,
    required EmergencyContact contact,
  }) {
    return {
      'id': contact.id,
      'wearer_id': wearerId,
      if (contact.contactUserId != null)
        'contact_user_id': contact.contactUserId,
      'name': contact.name,
      'phone': contact.phoneNumber.isEmpty ? null : contact.phoneNumber,
      'relationship': contact.relationship,
      'priority_order': contact.priorityOrder,
      'is_primary': contact.isPrimary,
      'can_receive_automatic_panic': contact.canReceiveAutomaticPanicAlerts,
      'can_receive_manual_sos': contact.canReceiveManualSos,
    };
  }
}
