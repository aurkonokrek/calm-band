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
