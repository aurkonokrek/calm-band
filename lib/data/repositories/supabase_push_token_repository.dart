import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for registering and invalidating FCM device tokens in
/// `public.fcm_device_tokens` under Supabase RLS.
class SupabasePushTokenRepository {
  SupabasePushTokenRepository(this._client);

  final SupabaseClient _client;

  Future<void> upsertToken({
    required String userId,
    required String token,
    String platform = 'android',
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _client.from('fcm_device_tokens').upsert({
      'user_id': userId,
      'token': token,
      'platform': platform,
      'is_active': true,
      'updated_at': now,
      'last_seen_at': now,
    }, onConflict: 'user_id,token');
  }

  Future<void> deactivateToken({
    required String userId,
    required String token,
  }) async {
    await _client
        .from('fcm_device_tokens')
        .update({
          'is_active': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .eq('token', token);
  }
}
