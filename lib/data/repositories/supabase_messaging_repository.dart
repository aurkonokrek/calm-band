import 'package:supabase_flutter/supabase_flutter.dart';

class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.kind,
    required this.updatedAt,
    this.alertId,
    this.lastMessage,
    this.lastMessageAt,
  });

  final String id;
  final String kind;
  final String? alertId;
  final DateTime updatedAt;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  bool get isEmergency => kind == 'emergency';

  factory ConversationSummary.fromMap(Map<String, dynamic> map) {
    return ConversationSummary(
      id: map['id'] as String,
      kind: (map['kind'] as String?) ?? 'direct',
      alertId: map['alert_id'] as String?,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      lastMessage: map['last_message'] as String?,
      lastMessageAt: DateTime.tryParse(map['last_message_at'] as String? ?? ''),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      senderId: map['sender_id'] as String,
      body: (map['body'] as String?) ?? '',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Repository for normal (direct) and emergency-scoped conversations backed by
/// `public.conversations`, `public.conversation_participants`, and `public.messages`.
class SupabaseMessagingRepository {
  SupabaseMessagingRepository(this._client);

  final SupabaseClient _client;

  Future<List<ConversationSummary>> fetchConversations() async {
    final rows = await _client
        .from('conversations')
        .select('id, kind, alert_id, updated_at')
        .order('updated_at', ascending: false);

    final summaries = <ConversationSummary>[];
    for (final raw in rows as List<dynamic>) {
      final map = raw as Map<String, dynamic>;
      final conversationId = map['id'] as String;
      final messageRows = await _client
          .from('messages')
          .select('body, created_at')
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: false)
          .limit(1);

      final latest = messageRows.isEmpty ? null : messageRows.first;
      summaries.add(
        ConversationSummary.fromMap(<String, dynamic>{
          ...map,
          if (latest != null) 'last_message': latest['body'],
          if (latest != null) 'last_message_at': latest['created_at'],
        }),
      );
    }
    return summaries;
  }

  Future<String> getOrCreateDirectConversation(String otherUserId) async {
    final id = await _client.rpc(
      'get_or_create_direct_conversation',
      params: {'p_other_user_id': otherUserId},
    );
    return id as String;
  }

  Future<String> getOrCreateEmergencyConversation(String alertId) async {
    final id = await _client.rpc(
      'get_or_create_emergency_conversation',
      params: {'p_alert_id': alertId},
    );
    return id as String;
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromMap).toList());
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': senderId,
      'body': trimmed,
    });
  }

  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    await _client
        .from('conversation_participants')
        .update({'last_read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('user_id', userId);
  }
}
