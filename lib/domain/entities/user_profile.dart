/// Validates and normalizes Calm Band usernames (`^[a-z0-9_]{3,24}$`).
abstract final class UsernameValidator {
  static final RegExp _pattern = RegExp(r'^[a-z0-9_]{3,24}$');

  static String normalize(String raw) =>
      raw.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');

  static String? validate(String? raw) {
    final normalized = normalize(raw ?? '');
    if (normalized.isEmpty) return 'Username is required';
    if (normalized.length < 3 || normalized.length > 24) {
      return 'Username must be 3–24 characters';
    }
    if (!_pattern.hasMatch(normalized)) {
      return 'Use only lowercase letters, numbers, and underscores';
    }
    return null;
  }
}

/// User profile entity backed by `public.profiles` in Supabase.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    this.email,
    this.username,
    this.calmbandId,
    this.canActAsWearer = true,
    this.canActAsContact = true,
    this.notificationsEnabled = true,
    this.themeMode = 'system',
    this.contactDefaultActiveOnly = false,
  });

  final String id;
  final String fullName;
  final String? email;
  final String? username;
  final String? calmbandId;
  final bool canActAsWearer;
  final bool canActAsContact;
  final bool notificationsEnabled;
  final String themeMode;
  final bool contactDefaultActiveOnly;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      email: map['email'] as String?,
      username: map['username'] as String?,
      calmbandId: map['calmband_id'] as String?,
      canActAsWearer: (map['can_act_as_wearer'] as bool?) ?? true,
      canActAsContact: (map['can_act_as_contact'] as bool?) ?? true,
      notificationsEnabled: (map['notifications_enabled'] as bool?) ?? true,
      themeMode: (map['theme_mode'] as String?) ?? 'system',
      contactDefaultActiveOnly:
          (map['contact_default_active_only'] as bool?) ?? false,
    );
  }
}
