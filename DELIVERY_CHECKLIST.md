# Calm Band — Delivery Checklist

| Requirement | Status | Notes |
| :--- | :--- | :--- |
| Flutter application source organized | **Included** | `lib/`, `android/`, `test/`, `pubspec.yaml` |
| Existing application functionality inspected | **Verified locally** | Demo flows, auth integration, repositories, connections, messaging, notifications, and hardware boundaries reviewed |
| Android Supabase configuration | **Implemented and endpoint verified** | Existing project URL/client publishable key are bundled as defaults; Auth settings endpoint returned HTTP 200. Existing-account login still requires password entry. |
| Normal direct messaging | **Implemented; live behavior not verified** | Direct conversation RPC and Realtime client implementation exist |
| Emergency-specific messaging | **Implemented; live behavior not verified** | Alert-scoped conversation RPC and chat UI exist separately from direct messaging |
| Supabase migrations reviewed | **Included** | `Backend/migrations/001` through `007` reviewed; timestamped CLI migrations are under `supabase/migrations/`. |
| Live Supabase migration 007 | **Applied and tracked** | Remote migration list matches local `20261217064100`; the SQL was applied and verified before its history record was reconciled. |
| Supabase RLS and Realtime | **Verified in SQL** | RLS is enabled on 14 public application tables; Realtime includes connections, conversations, messages, notifications, and alerts. |
| Edge Function included | **Included** | `supabase/functions/send-alert-push/index.ts` included; deployed secrets and live status require external verification |
| Edge Function deployed | **Verified** | `send-alert-push` deployed and unauthenticated POST rejected with HTTP 401. Firebase secrets are configured as secret names. |
| Firebase Android identity reviewed | **Verified in source** | Firebase project `calm-band` and Android package `com.calmband.app` match in existing client configuration |
| Firebase secrets handled | **Review complete** | Client `google-services.json` is included; private service credentials must remain outside Git |
| Automated QA | **Passed locally** | `flutter pub get`, Dart formatting, `flutter analyze`, and `flutter test` (41 tests) passed |
| Fresh debug APK | **Built** | `build/app/outputs/flutter-apk/app-debug.apk` |
| Physical two-device testing | **Pending** | Registration, connection, messaging, push, acknowledgement, and resolution require external testing |
| Physical ESP32 integration | **Pending** | Hardware transport and sensor implementation remain outside the current application scope |
| Clean final archive | **In preparation** | Existing original archive remains untouched until the clean archive is independently verified |
| Android APK verification | **Verified** | Preserved APK package `com.calmband.app`, version `1.0.0` (versionCode `1`), SDK 24 minimum, target 36. SHA-256 recorded in the handoff report. |
| Windows build | **Stopped / excluded** | No Windows build or compilation activity will be included; Windows support is not part of the Android-only delivery target. |
| Cross-account messaging and FCM | **Pending external testing** | Separate accounts and physical Android devices are required. |
| GitHub Release | **Published** | `Calm Band Android v1.0.0` with the APK and clean ZIP assets confirmed. |
