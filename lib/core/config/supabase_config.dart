/// Environment-driven Supabase configuration using `--dart-define`.
///
/// Never hardcode credentials or service-role keys in source code.
/// Pass at runtime/build time:
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _legacyAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Active publishable key (prefers `SUPABASE_PUBLISHABLE_KEY`, with
  /// backward-compatible fallback to `SUPABASE_ANON_KEY`).
  static String get publishableKey =>
      _publishableKey.trim().isNotEmpty ? _publishableKey : _legacyAnonKey;

  /// True only when both URL and publishable key are provided via `--dart-define`.
  static bool get isConfigured =>
      url.trim().isNotEmpty && publishableKey.trim().isNotEmpty;
}
