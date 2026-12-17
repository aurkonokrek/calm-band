import 'package:supabase_flutter/supabase_flutter.dart';

/// Represents a pending or historical emergency contact invitation.
class ContactInvitation {
  const ContactInvitation({
    required this.id,
    required this.wearerId,
    required this.emergencyContactId,
    required this.inviteeEmail,
    required this.status,
    required this.expiresAt,
  });

  final String id;
  final String wearerId;
  final String emergencyContactId;
  final String inviteeEmail;
  final String status;
  final DateTime expiresAt;

  factory ContactInvitation.fromMap(Map<String, dynamic> map) {
    return ContactInvitation(
      id: map['id'] as String,
      wearerId: map['wearer_id'] as String,
      emergencyContactId: map['emergency_contact_id'] as String,
      inviteeEmail: map['invitee_email'] as String,
      status: map['status'] as String,
      expiresAt:
          DateTime.tryParse(map['expires_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Repository for Wearer-to-Contact account linking via `contact_invitations`
/// and privileged RPCs (`create_contact_invitation`, `respond_to_contact_invitation`).
class SupabaseContactInvitationRepository {
  SupabaseContactInvitationRepository(this._client);

  final SupabaseClient _client;

  Future<String> createInvitation({
    required String emergencyContactId,
    required String inviteeEmail,
  }) async {
    final result = await _client.rpc(
      'create_contact_invitation',
      params: {
        'p_emergency_contact_id': emergencyContactId,
        'p_invitee_email': inviteeEmail.trim(),
      },
    );
    return result as String;
  }

  Future<List<ContactInvitation>> fetchIncomingInvitations() async {
    final rows = await _client
        .from('contact_invitations')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((row) => ContactInvitation.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> respondToInvitation({
    required String invitationId,
    required bool accept,
  }) async {
    await _client.rpc(
      'respond_to_contact_invitation',
      params: {'p_invitation_id': invitationId, 'p_accept': accept},
    );
  }
}
