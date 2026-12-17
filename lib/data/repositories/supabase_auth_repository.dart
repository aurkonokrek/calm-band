import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/user_profile.dart';

/// Result of a sign-up attempt, distinguishing immediate session creation
/// from pending email confirmation.
class AuthSignUpResult {
  const AuthSignUpResult({
    required this.requiresEmailConfirmation,
    this.session,
  });

  final bool requiresEmailConfirmation;
  final Session? session;
}

/// Repository wrapping Supabase Auth and `public.profiles` reads.
///
/// Profile rows are created automatically by the `handle_new_user()` database
/// trigger on `auth.users` insert; this repository never inserts duplicate
/// profile rows manually.
class SupabaseAuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: <String, dynamic>{'full_name': fullName.trim()},
    );
    return AuthSignUpResult(
      requiresEmailConfirmation: response.session == null,
      session: response.session,
    );
  }

  Future<Session?> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return response.session;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> resetPasswordForEmail(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> resendSignUpConfirmation(String email) async {
    await _client.auth.resend(type: OtpType.signup, email: email.trim());
  }

  Future<UserProfile?> fetchProfile(String userId) async {
    final data = await _client
        .from('profiles')
        .select(
          'id, full_name, email, username, calmband_id, can_act_as_wearer, can_act_as_contact, notifications_enabled, theme_mode, contact_default_active_only',
        )
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return UserProfile.fromMap(data);
  }

  Future<void> updateNotificationsEnabled({
    required String userId,
    required bool enabled,
  }) async {
    await _client
        .from('profiles')
        .update({'notifications_enabled': enabled})
        .eq('id', userId);
  }

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    required String username,
  }) async {
    await _client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'username': UsernameValidator.normalize(username),
        })
        .eq('id', userId);
  }

  Future<void> updatePreferences({
    required String userId,
    String? themeMode,
    bool? contactDefaultActiveOnly,
  }) async {
    final updates = <String, dynamic>{};
    if (themeMode != null) updates['theme_mode'] = themeMode;
    if (contactDefaultActiveOnly != null) {
      updates['contact_default_active_only'] = contactDefaultActiveOnly;
    }
    if (updates.isEmpty) return;
    await _client.from('profiles').update(updates).eq('id', userId);
  }
}
