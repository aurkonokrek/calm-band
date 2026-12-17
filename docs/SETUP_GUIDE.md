# Calm Band — Setup Guide

## Prerequisites
- Flutter SDK and Dart SDK compatible with `pubspec.yaml` (`Dart ^3.14.3`).
- Android SDK/Android Studio for Android builds.
- Optional Supabase project and Firebase Android configuration for cloud mode.

## Install dependencies
```powershell
cd C:\Users\MARK AURKO\Documents\Calm-Band\calm_band
flutter pub get
```

## Run with the configured Supabase project
The Android application includes the existing project's client URL and publishable key. Supabase initializes before the app UI, so ordinary sign-in requires no developer-provided Dart defines:
```powershell
flutter run
```

## Optional project override
Use public, non-secret values only:
```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

The legacy `SUPABASE_ANON_KEY` Dart define is supported only when it is a JWT with the `anon` role. Secret/service-role keys are rejected as client configuration. `.env.example` is a template and is not automatically loaded by Flutter.

## Intentional local demo mode
Demo mode is opt-in and does not authenticate users or create a Supabase session:
```powershell
flutter run --dart-define=CALM_BAND_DEMO_MODE=true
```

## Database migrations
Apply migrations in numeric order in the target Supabase project:
```text
Backend/migrations/001_initial_schema.sql
Backend/migrations/002_rls_and_functions.sql
Backend/migrations/003_fcm_and_contact_linking.sql
Backend/migrations/004_windows_wns_and_notification_prefs.sql
Backend/migrations/005_identity_connections_notifications.sql
Backend/migrations/006_messaging_and_emergency_chat.sql
Backend/migrations/007_profile_connections_and_messaging_hardening.sql
```

A migration file's presence is not evidence that migrations were applied or that RLS and Realtime were externally verified.

## Firebase Android
`android/app/google-services.json` belongs at the app module and matches package `com.calmband.app` for Firebase project `calm-band`. Edge Function Firebase credentials belong only in Supabase secrets.

## Analysis, tests, and debug APK
```powershell
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`.
