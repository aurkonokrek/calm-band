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

## Run in local demo mode
No Supabase Dart defines are required:
```powershell
flutter run
```

## Run with Supabase
Use public, non-secret values only:
```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

The legacy `SUPABASE_ANON_KEY` Dart define is still supported as a fallback. Never include `SUPABASE_SERVICE_ROLE_KEY` in the Flutter app.

## Database migrations
Apply migrations in numeric order in the target Supabase project:
```text
Backend/migrations/001_initial_schema.sql
Backend/migrations/002_rls_and_functions.sql
Backend/migrations/003_fcm_and_contact_linking.sql
Backend/migrations/004_windows_wns_and_notification_prefs.sql
Backend/migrations/005_identity_connections_notifications.sql
Backend/migrations/006_messaging_and_emergency_chat.sql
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
