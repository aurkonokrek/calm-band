# Calm Band — Delivery Checklist

| Requirement | Status | Notes |
| :--- | :--- | :--- |
| Flutter application source organized | **Included** | `lib/`, `android/`, `test/`, `pubspec.yaml` |
| Existing application functionality inspected | **Verified locally** | Demo flows, auth integration, repositories, connections, messaging, notifications, and hardware boundaries reviewed |
| Authentication implementation reviewed | **Implemented; external deployment not verified** | Supabase Auth and profile repositories exist in source |
| Normal direct messaging | **Implemented; live behavior not verified** | Direct conversation RPC and Realtime client implementation exist |
| Emergency-specific messaging | **Implemented; live behavior not verified** | Alert-scoped conversation RPC and chat UI exist separately from direct messaging |
| Supabase migrations reviewed | **Included** | `Backend/migrations/001` through `007` reviewed; migration `007` adds connected-profile RPC and messaging hardening. Remote migration execution requires approval and external verification. |
| Edge Function included | **Included** | `supabase/functions/send-alert-push/index.ts` included; deployed secrets and live status require external verification |
| Firebase Android identity reviewed | **Verified in source** | Firebase project `calm-band` and Android package `com.calmband.app` match in existing client configuration |
| Firebase secrets handled | **Review complete** | Client `google-services.json` is included; private service credentials must remain outside Git |
| Automated QA | **Passed locally** | `flutter pub get`, `dart format lib test`, `flutter analyze`, and `flutter test` (40 tests) succeeded |
| Fresh debug APK | **Built** | `build/app/outputs/flutter-apk/app-debug.apk` |
| Physical two-device testing | **Pending** | Registration, connection, messaging, push, acknowledgement, and resolution require external testing |
| Physical ESP32 integration | **Pending** | Hardware transport and sensor implementation remain outside the current application scope |
| Clean final archive | **In preparation** | Existing original archive remains untouched until the clean archive is independently verified |
| Android APK verification | **Verified** | Preserved APK package `com.calmband.app`, version `1.0.0` (versionCode `1`), SDK 24 minimum, target 36. SHA-256 recorded in the handoff report. |
| Windows build | **Stopped / excluded** | No Windows build or compilation activity will be included; Windows support is not part of the Android-only delivery target. |
