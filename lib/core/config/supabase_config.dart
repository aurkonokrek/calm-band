import 'dart:convert';

/// Central Supabase client configuration.
///
/// The publishable key is intentionally client-visible. Never put a secret or
/// service-role key in this application.
abstract final class SupabaseConfig {
  static const String _defaultUrl = 'https://psrpnblsqwkiveppvirk.supabase.co';
  static const String _defaultPublishableKey =
      'sb_publishable_wMxB3QRmdp90tQxa586vWw_0emdHHyx';

  static const String _definedUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _definedPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _legacyAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const bool isDemoMode = bool.fromEnvironment(
    'CALM_BAND_DEMO_MODE',
    defaultValue: false,
  );

  static const bool _hasBuildOverrides =
      _definedUrl != '' || _definedPublishableKey != '' || _legacyAnonKey != '';

  static const String url = _hasBuildOverrides ? _definedUrl : _defaultUrl;

  static const String publishableKey = _hasBuildOverrides
      ? (_definedPublishableKey != '' ? _definedPublishableKey : _legacyAnonKey)
      : _defaultPublishableKey;

  static bool get isConfigured =>
      !isDemoMode && isValidConfiguration(url, publishableKey);

  static bool isValidConfiguration(String url, String key) {
    final parsedUrl = Uri.tryParse(url.trim());
    final hasValidUrl =
        parsedUrl != null &&
        parsedUrl.hasAuthority &&
        (parsedUrl.scheme == 'https' ||
            (parsedUrl.scheme == 'http' &&
                (parsedUrl.host == 'localhost' ||
                    parsedUrl.host == '127.0.0.1')));
    final trimmedKey = key.trim();
    final hasClientKey =
        trimmedKey.startsWith('sb_publishable_') ||
        (trimmedKey.startsWith('eyJ') && _isLegacyAnonKey(trimmedKey));

    return hasValidUrl && hasClientKey;
  }

  static bool _isLegacyAnonKey(String key) {
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map<String, dynamic> && payload['role'] == 'anon';
    } on FormatException {
      return false;
    }
  }
}
