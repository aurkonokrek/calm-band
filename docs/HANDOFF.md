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

## Remaining responsibility
Complete two-device testing with real authenticated accounts, external backend credentials, and notification permissions. Hardware integration must use `HardwareTelemetryPacket` and `WearableHardwareGateway` without replacing the local simulation fallback.
