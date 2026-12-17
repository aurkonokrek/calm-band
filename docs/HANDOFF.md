# Calm Band — Delivery Handoff

## Verified locally
- `flutter pub get` succeeded.
- `dart format --output=none --set-exit-if-changed lib test` reported no changes.
- `flutter analyze` reported no issues.
- `flutter test` passed all 40 tests.
- The preserved Android APK is readable and verified for package `com.calmband.app`, version `1.0.0`, versionCode `1`, minimum SDK `24`, and target SDK `36`.
- Firebase and Android identities match for `calm-band` / `com.calmband.app` in the source configuration.
- Normal direct messaging and emergency alert-scoped messaging are separate implementations in both SQL and Dart source.

## Included source and configuration
- Flutter source: `lib/`, `test/`, `pubspec.yaml`, `pubspec.lock`.
- Android project: `android/`.
- SQL migrations: `Backend/migrations/001` through `007`.
- Edge Function: `supabase/functions/send-alert-push/index.ts`.
- Firebase Android client: `android/app/google-services.json`.
- Environment template: `.env.example` with placeholders only.

## Android-only scope
Windows, Linux, and macOS builds are excluded from this delivery target. No further cross-platform build activity is required.

## Not externally verified
- Target Supabase migration and RLS execution.
- Live Supabase Auth and Realtime behavior.
- Edge Function secret configuration and deployment state.
- FCM delivery across device states.
- Normal and emergency messaging across real accounts.
- Physical ESP32/BLE/Wi-Fi/sensor integration.
- Production signing and store readiness.

## Live Supabase status
- Existing project: Calm Band (`psrpnblsqwkiveppvirk`)
- Dashboard migration history previously ended at `006_messaging_and_emergency_chat`.
- Migration `007_profile_connections_and_messaging_hardening.sql` was applied through the authenticated SQL Editor.
- `get_connected_profiles()` exists and is authenticated/SECURITY DEFINER; its public return shape is limited to profile ID, full name, username, and Calm Band ID.
- RLS is enabled on all 14 public application tables.
- Realtime publication includes `connection_requests`, `conversations`, `messages`, `notifications`, and `stress_alerts`.
- `send-alert-push` is deployed and accepts the hardened source; an unauthenticated POST was rejected with HTTP 401 `Missing Authorization`.
- Firebase project, client-email, and private-key secrets exist in encrypted Supabase secret storage. Secret values were not read or printed.

## Remaining responsibility
Complete two-device testing with real authenticated accounts, external backend credentials, and notification permissions. Hardware integration must use `HardwareTelemetryPacket` and `WearableHardwareGateway` without replacing the local simulation fallback.

## Remaining manual verification inputs
Provide two authenticated Calm Band test accounts and at least two Android sessions (two devices or one device plus one emulator). The accounts should be able to receive email/password credentials or be available to sign in in the app.

One account will act as Wearer and the other as Emergency Contact. The test must cover:
- accepted connection visibility and normal direct messaging;
- manual SOS or automatic-panic alert creation;
- Emergency Contact notification reception and acknowledgement;
- emergency alert-scoped replies;
- FCM foreground, background, and terminated-state delivery;
- attempt by a third unrelated account to open the private conversation or alert.

No APK or ZIP regeneration is required before this verification.

## Live external testing remaining
- Separate authenticated accounts and physical Android devices are required for cross-account connection, direct messaging, emergency messaging, FCM foreground/background delivery, and Notification Center verification.
- Supabase CLI login could not complete because the browser login session returned a CLI authorization error. Production schema/function changes were therefore applied through the authenticated dashboard SQL editor.
