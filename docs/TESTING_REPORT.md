# Calm Band — Testing Report

## Verification performed
- **Dependency resolution:** `flutter pub get` succeeded.
- **Dart formatting:** `dart format --output=none --set-exit-if-changed lib test` completed with no remaining changes.
- **Static analysis:** `flutter analyze` completed with no issues.
- **Automated tests:** `flutter test` passed all 40 tests.
- **Android APK:** Preserved, readable, and package-metadata-verified.

## Verification scope
The automated suite validates local application behavior. It does not verify live Supabase migrations/RLS, Realtime delivery, FCM delivery, physical devices, or ESP32 hardware.

## External testing still required
- Apply migration `007_profile_connections_and_messaging_hardening.sql` to the intended target environment through an approved migration process.
- Test authenticated account registration and profile creation.
- Test accepted connections and connected-profile lookup.
- Test direct and emergency conversation creation and Realtime delivery on separate devices.
- Test FCM foreground, background, terminated-state, and token-refresh behavior.

## Android APK verification
- **Artifact source:** Untouched original final handoff archive.
- **Package:** `com.calmband.app`
- **Application label:** `Calm Band`
- **Version:** `1.0.0` / versionCode `1`
- **Minimum SDK:** `24`
- **Target SDK:** `36`
- **Artifact size:** `198485641` bytes
- **SHA-256:** `232da6c77db4a4c0d5b2f2af93dccd640b80982bfcb5875d95d7928a2c511e2b`
- Metadata was verified with the Android SDK `aapt` tool.

## Android-only delivery scope
Windows compilation and packaging are explicitly excluded. No further Windows build or troubleshooting is included in this delivery target.

## Production Supabase verification
- Existing project: Calm Band (`psrpnblsqwkiveppvirk`)
- Migration `007_profile_connections_and_messaging_hardening.sql`: applied through authenticated dashboard SQL editor.
- `get_connected_profiles()`: exists, is SECURITY DEFINER, and is executable by authenticated users.
- RLS: enabled on all 14 public application tables inspected.
- Realtime: published `connection_requests`, `conversations`, `messages`, `notifications`, and `stress_alerts`.
- Edge Function: `send-alert-push` deployed 4 minutes before verification; unauthenticated POST returned HTTP 401 `Missing Authorization`.
- Firebase secrets: names and configuration presence verified; values were not read or printed.
- Live cross-account direct messaging, emergency messaging, alert delivery, and FCM behavior: not verified without separate accounts and physical Android devices.

## GitHub release verification
- Release: Calm Band Android v1.0.0
- URL: https://github.com/aurkonokrek/calm-band/releases/tag/v1.0.0
- Release assets confirmed on the edit page:
  - `Calm-Band-app-debug-preserved.apk`
  - `Calm-Band-Final-Handoff-CLEAN.zip`
