import 'package:supabase_flutter/supabase_flutter.dart';

/// Publicly discoverable Calm Band user summary (never includes email).
class PublicUserSummary {
  const PublicUserSummary({
    required this.id,
    required this.fullName,
    this.username,
    this.calmbandId,
  });

  final String id;
  final String fullName;
  final String? username;
  final String? calmbandId;

  String get displayName => fullName.isNotEmpty
      ? fullName
      : (username ?? calmbandId ?? 'Calm Band User');

  factory PublicUserSummary.fromMap(Map<String, dynamic> map) {
    return PublicUserSummary(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      username: map['username'] as String?,
      calmbandId: map['calmband_id'] as String?,
    );
  }
}

class ConnectionRequestItem {
  const ConnectionRequestItem({
    required this.id,
    required this.requesterId,
    required this.recipientId,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String requesterId;
  final String recipientId;
  final String status;
  final DateTime createdAt;

  factory ConnectionRequestItem.fromMap(Map<String, dynamic> map) {
    return ConnectionRequestItem(
      id: map['id'] as String,
      requesterId: map['requester_id'] as String,
      recipientId: map['recipient_id'] as String,
      status: map['status'] as String,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Repository for Calm Band user discovery, connection requests, and connections.
class SupabaseConnectionsRepository {
  SupabaseConnectionsRepository(this._client);

  final SupabaseClient _client;

  Future<List<PublicUserSummary>> searchUsers(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    final rows = await _client.rpc(
      'search_calmband_users',
      params: {'p_query': trimmed},
    );
    return (rows as List<dynamic>)
        .map((r) => PublicUserSummary.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Future<String> sendRequest(String recipientId) async {
    final res = await _client.rpc(
      'send_connection_request',
      params: {'p_recipient_id': recipientId},
    );
    return res as String;
  }

  Future<void> respondRequest({
    required String requestId,
    required String action,
  }) async {
    await _client.rpc(
      'respond_connection_request',
      params: {'p_request_id': requestId, 'p_action': action},
    );
  }

  Future<List<ConnectionRequestItem>> fetchPendingRequests() async {
    final rows = await _client
        .from('connection_requests')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => ConnectionRequestItem.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Stream<List<ConnectionRequestItem>> watchPendingRequests() {
    return _client
        .from('connection_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending')
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ConnectionRequestItem.fromMap).toList());
  }

  Future<List<String>> fetchConnectedUserIds(String currentUserId) async {
    final rows = await _client
        .from('user_connections')
        .select('user_a, user_b')
        .or('user_a.eq.$currentUserId,user_b.eq.$currentUserId');

    return (rows as List<dynamic>).map((r) {
      final map = r as Map<String, dynamic>;
      final a = map['user_a'] as String;
      final b = map['user_b'] as String;
      return a == currentUserId ? b : a;
    }).toList();
  }

  Future<List<PublicUserSummary>> fetchConnectedProfiles(
    String currentUserId,
  ) async {
    final ids = await fetchConnectedUserIds(currentUserId);
    if (ids.isEmpty) return const [];
    final rows = await _client.rpc('get_connected_profiles');
    return (rows as List<dynamic>)
        .map((r) => PublicUserSummary.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Future<void> removeConnection({
    required String currentUserId,
    required String otherUserId,
  }) async {
    final a = currentUserId.compareTo(otherUserId) < 0
        ? currentUserId
        : otherUserId;
    final b = currentUserId.compareTo(otherUserId) < 0
        ? otherUserId
        : currentUserId;
    await _client
        .from('user_connections')
        .delete()
        .eq('user_a', a)
        .eq('user_b', b);
  }
}
