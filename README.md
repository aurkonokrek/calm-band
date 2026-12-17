# Calm Band

Calm Band is a Flutter application for wearable heart-rate monitoring, panic-episode alert workflows, manual SOS dispatch, emergency-contact response, persistent account connections, and separate normal/emergency in-app messaging.

## Current Delivery Status

- Supabase account registration, sign-in, password recovery, and session restoration are enabled by default for the existing project. Demo workspaces are separate and only enabled with `CALM_BAND_DEMO_MODE=true`.
- Supabase Auth, profiles, connections, alerts, notification center, direct messaging, and emergency-scoped messaging implementations are present in the source.
- Firebase Android FCM is implemented in source; push delivery still requires device/account testing.
- Supabase Auth uses the existing project's bundled client URL/publishable key by default; no `.env` or Dart define is required for ordinary Android builds.
- All biometric telemetry and ESP32 device workflows remain simulated; physical hardware integration is not implemented.

---

## Hardware Team — Start Here

**Current Integration Status:** All biometric telemetry, device pairing, and alert notifications in this build are **simulated locally**. Physical ESP32 communication (BLE/Wi-Fi) and real remote push/SMS notifications are **not yet implemented or tested**.

Before writing transport code, the hardware team should:
1. Read the complete [ESP32 Hardware Integration Guide](docs/HARDWARE_INTEGRATION.md).
2. Confirm the ESP32 board, attached biometric sensors, and communication protocol (BLE vs. Wi-Fi — neither is assumed yet).
3. Align ESP32 firmware output with `HardwareTelemetryPacket` (`lib/domain/entities/hardware_telemetry_packet.dart`).
4. Implement `WearableHardwareGateway` (`lib/domain/repositories/wearable_hardware_gateway.dart`) and wire a hardware-backed `WearableTelemetryRepository` via `wearableRepositoryProvider` (`lib/app/di/app_providers.dart`), keeping `MockWearableSimulator` intact as the fallback.

---

## Key Features

- **Onboarding & Role Selection**: Guided 3-step introduction and interactive role switcher for demonstrating both **Wearer** and **Emergency Contact** workflows in a single session.
- **Wearer Workspace**:
  - **Monitor**: Live simulated heart-rate telemetry with a 270-degree radial BPM gauge, custom-painted trend waveform (`Min` / `Avg` / `Max` + sample time range), 4-state detection indicator, 1.5-second press-and-hold **Manual Emergency SOS** (with brief-tap protection), and interactive simulation controls (`Resting Baseline`, `Elevated HR (Non-Panic)`, `Trigger Simulated Panic Detection`).
  - **Alerts**: Timeline-based alert history with 6 functional filters (`All`, `Automatic Panic`, `Manual SOS`, `Active`, `Acknowledged`, `Resolved`).
  - **Contacts**: Personal safety network management with primary contact selection, add/edit/remove actions, and independent per-contact toggles for **Automatic Panic Alerts** and **Manual SOS Alerts**.
  - **Settings, Device Pairing & Device Management**: Local session monitoring/theme preferences, protocol-agnostic simulated ESP32 scan/pair/failure/retry workflow, and device status management.
- **Emergency Contact Workspace**:
  - **Alert Inbox**: Priority unacknowledged-alert banner, contact and active-only filters, and timeline alert feed.
  - **Alert Details**: Trigger source, wearer context, BPM snapshot, delivery log, emergency-services disclaimer, and **Acknowledge** / **Mark Resolved** lifecycle actions.
  - **Wearer Status**: Linked wearer connection status, latest simulated BPM, active alert count, and explicit `Unavailable` status for unsupported metrics (`HRV`, `GSR`, `Skin Temperature`, `GPS`).
  - **Contact Settings**: Linked wearer summary, default active-only inbox preference, Light/Dark/System theme mode, and responder guidance.
- **Light & Dark Themes**: Full Material 3 Light and Dark theme support with responsive layouts tested from `320x568` mobile up to `1280x800` desktop/web.

---

## User Roles

| Role | Purpose |
| --- | --- |
| **Wearer** | Monitors simulated heart-rate telemetry, triggers Manual SOS, manages emergency contacts, and configures simulated device pairing and preferences. |
| **Emergency Contact** | Receives simulated in-app alerts, inspects wearer status and alert details, and acknowledges or resolves active alerts. |

---

## Technology Stack

- **Framework**: Flutter (Material 3)
- **Language**: Dart (`^3.14.3`)
- **State Management**: Riverpod (`flutter_riverpod: ^2.6.1`)
- **UI Package**: `material_ui: ^1.1.0`, `cupertino_icons: ^1.0.8`
- **Architecture**: Feature-first clean layering (`domain` -> `data` -> `features` + `app`/`core`)

---

## Project Architecture & Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                  # Root MaterialApp + themeMode wiring
│   ├── di/app_providers.dart     # Riverpod providers & state notifiers
│   ├── router/                   # RouteNames & AppRouter
│   └── theme/                    # AppColors, AppSpacing, AppTheme, AppTypography
├── core/
│   ├── constants/                # DetectionConfig (sampling, cooldown, SOS hold)
│   ├── utils/                    # DateTimeUtils, StatusColorUtils
│   └── widgets/                  # Shared UI components (StatusBadge, SettingsSection, etc.)
├── data/
│   ├── datasources/mock/         # MockWearableSimulator
│   ├── repositories/             # Repository implementations (alerts, contacts, telemetry)
│   └── services/                 # MockAlertNotificationGateway
├── domain/
│   ├── entities/                 # BiometricReading, StressAlert, WearableStatus, HardwareTelemetryPacket, etc.
│   └── repositories/             # Abstract contracts (WearableTelemetryRepository, WearableHardwareGateway)
└── features/
    ├── alerts/                   # Shared AlertSummaryCard
    ├── auth_onboarding/          # OnboardingScreen & RoleSelectionScreen
    ├── emergency_contact_dashboard/  # Contact tabs, AlertDetailScreen, ContactSettingsScreen
    └── wearer_dashboard/         # Monitor/Alerts/Contacts tabs, Settings, Device Pairing & Management
docs/
└── HARDWARE_INTEGRATION.md       # ESP32 hardware-team integration & handoff guide
test/
├── domain/entities/              # Domain & HardwareTelemetryPacket unit tests
├── data/                         # Simulation & alert propagation tests
├── features/                     # Wearer, Contact, Settings & Device widget flow tests
└── widget_test.dart              # Onboarding, Role Selection & theme tests
```

---

## Prerequisites & Setup

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.14.3`).
2. Verify your environment:
   ```bash
   flutter doctor
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```

---

## Running the Application

```bash
# Run on a connected Android device/emulator or desktop
flutter run

# Run in Chrome (Web)
flutter run -d chrome
```

Android builds use the existing Calm Band Supabase URL and client publishable key by default. No `.env` file or per-user developer setup is required to sign in. The publishable key is intended for client applications; never use a Supabase secret/service-role key here.

To intentionally run the local demo without cloud authentication, build with `--dart-define=CALM_BAND_DEMO_MODE=true`.

---

## Running Analysis & Tests

```bash
# Static analysis
flutter analyze

# Run all unit and widget tests
flutter test
```

> **Windows Proxy Note:** If your environment sets `HTTP_PROXY` / `HTTPS_PROXY` without excluding localhost, `flutter test` may receive HTTP 403 when connecting to `127.0.0.1`. Set `NO_PROXY=127.0.0.1,localhost` before running tests:
> ```powershell
> $env:NO_PROXY = "127.0.0.1,localhost"
> flutter test
> ```

---

## Building the Android Release APK

```bash
flutter build apk --release
```

The release APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Current Prototype Limitations

- **Simulated Hardware**: All heart-rate readings, panic-detection events, and device scan/pairing flows are generated locally by `MockWearableSimulator`. Physical ESP32 BLE/Wi-Fi communication is **not** implemented yet.
- **In-App Notifications Only**: `MockAlertNotificationGateway` records notifications inside the single app session; real push notifications and SMS delivery are not implemented.
- **Demo Workspaces**: Wearer and Emergency Contact demo workspaces use local in-memory state. Real account registration and sign-in use Supabase Auth; demo mode is separately and explicitly selected.
- **Non-Diagnostic Scope**: Physiological readings provide context only and do not constitute a medical diagnosis or automated emergency-service dispatch.

---

## Supabase configuration

The Android app is preconfigured for the existing Calm Band Supabase project. For a development or staging override, use only a project URL and client publishable/anon key:

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

Build-time overrides must provide both values. If an override is omitted, the built-in production client configuration is used. `.env.example` is a reference template and is not automatically loaded by Flutter.

See `docs/BACKEND_SETUP.md`, `docs/BACKEND_INTEGRATION.md`, and `docs/SUPABASE_BACKEND_ARCHITECTURE_AUDIT.md` for migration and authorization details.

---

## Hardware Integration Documentation

For ESP32 firmware responsibilities, the expected telemetry JSON packet schema, connection lifecycle phases, and instructions for replacing the mock repository, see [docs/HARDWARE_INTEGRATION.md](docs/HARDWARE_INTEGRATION.md).
