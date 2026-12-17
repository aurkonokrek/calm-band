# Calm Band — Firebase & Android FCM Setup

## Android client identity
- Android application ID / namespace: `com.calmband.app`
- Firebase project: `calm-band`
- Client configuration: `android/app/google-services.json`

The current `google-services.json` is the standard Firebase Android client configuration. It identifies the package and Firebase app and is appropriate as repository/client configuration. Its API key is an app identifier, not a service-account private key. Do not report or copy private credentials into documentation.

## Implementation
- Firebase initialization and background FCM handler are in `lib/main.dart` and `lib/data/services/fcm_push_service.dart`.
- The Google Services Gradle plugin is applied by `android/app/build.gradle.kts`.
- Foreground notifications use `flutter_local_notifications` and the `calm_band_emergency_alerts` channel.
- FCM tokens are synchronized to `public.fcm_device_tokens` for authenticated users.
- Notification taps carry `alert_id` and navigate to alert detail UI.

## Server-side credentials
Keep Firebase service-account credentials and private keys as Supabase Edge Function secrets. Never store a service-account JSON or private key in this repository or the Flutter app.

## Required external verification
A successful Android build only verifies client compilation. FCM delivery requires the registered Android app, authorized Firebase project, notification permission, Supabase token synchronization, Edge Function deployment/secrets, and foreground/background/terminated-device testing.
