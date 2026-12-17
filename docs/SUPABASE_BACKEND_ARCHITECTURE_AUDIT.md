# Calm Band — Supabase Backend Architecture Audit

> **Current-status note:** This document contains the original architecture blueprint and later implementation analysis. Read it together with `docs/BACKEND_SETUP.md`, `docs/HANDOFF.md`, and `docs/KNOWN_LIMITATIONS.md`. Live Supabase deployment and end-to-end testing remain external verification tasks.

**Date:** 16 December 2026
**Project:** Calm Band (`calm_band`)
**Repository:** https://github.com/aurkonokrek/calm-band
**Target Backend:** Supabase (PostgreSQL, Auth, Realtime, Edge Functions)
**Scope:** Read-only architecture audit and integration blueprint. No source files, dependencies, or database tables were modified.

---

## 1. Existing Architecture Assessment

| Layer | Current Implementation | Key Files |
| --- | --- | --- |
| **Entry Point** | `WidgetsFlutterBinding.ensureInitialized()` + `ProviderScope(child: CalmBandApp())` | `lib/main.dart`, `lib/app/app.dart` |
| **Navigation** | Centralized `AppRouter.onGenerateRoute` with named routes (`RouteNames`) | `lib/app/router/app_router.dart`, `lib/app/router/route_names.dart` |
| **State Management** | Riverpod (`flutter_riverpod: ^2.6.1`): `StateProvider`, `Provider`, `StateNotifierProvider` (`WearableStateNotifier`, `AlertsNotifier`, `EmergencyContactsNotifier`) | `lib/app/di/app_providers.dart` |
| **Repositories** | Abstract domain contracts (`WearableTelemetryRepository`, `WearableHardwareGateway`, `AlertRepository`, `EmergencyContactRepository`) backed by in-memory/mock implementations | `lib/domain/repositories/*`, `lib/data/repositories/*` |
| **Data Models** | Immutable domain entities (`BiometricReading`, `EmergencyContact`, `StressAlert`, `WearableStatus`, `PanicDetectionEvent`, `HardwareTelemetryPacket`, `SimulatedNotificationRecord`, `UserRole`) | `lib/domain/entities/*` |
| **Services** | `MockAlertNotificationGateway` (in-memory simulated dispatch log) | `lib/data/services/mock_alert_notification_gateway.dart` |
| **Authentication** | **None.** Role selection (`Wearer` vs. `Emergency Contact`) is an in-memory UI switch (`RoleSelectionScreen`) | `lib/features/auth_onboarding/*` |
| **Local Storage** | **None.** `pubspec.yaml` has only `flutter_riverpod`, `material_ui`, and `cupertino_icons`. All state is session-scoped in memory. | `pubspec.yaml` |
| **Mock & Simulators** | `MockWearableSimulator` generates periodic `BiometricReading` streams, `WearableStatus`, and `PanicDetectionEvent`s | `lib/data/datasources/mock/mock_wearable_simulator.dart` |

---

## 2. Feature Inventory

| Feature | Current Implementation | Backend Requirements (Supabase) |
| --- | --- | --- |
| **User Registration & Login** | Not implemented; `OnboardingScreen` -> `RoleSelectionScreen` | Supabase Auth (email/password, magic link, or phone OTP) + session persistence |
| **User Profiles** | Hardcoded/session wearer context | `profiles` table linked 1:1 to `auth.users(id)` storing display name, role, preferences |
| **Emergency Contacts** | In-memory list via `EmergencyContactRepositoryImpl` | `emergency_contacts` table scoped to `wearer_id` with priority & per-alert-type permissions |
| **Wearable Device Registration** | Simulated scan/pair in `DevicePairingScreen` & `DeviceManagementScreen` | `wearable_devices` table storing `device_id`, `device_name`, `transport_type`, `wearer_id` |
| **Heart Rate Monitoring** | Live simulated BPM via `MockWearableSimulator` | `biometric_readings` time-series table + optional Realtime broadcast |
| **SpO2 Monitoring** | **Not implemented** in `BiometricReading` or `HardwareTelemetryPacket` | Add optional `spo2_percent` column if hardware supports it |
| **Stress Monitoring** | `stressScore` (0–100) + `PhysiologicalStressLevel` enum | Persist in `biometric_readings` (`stress_score`, `stress_level`) |
| **Historical Readings** | In-memory rolling buffer (14 initial, max 24 in `WearableStateNotifier`) | Paginated/time-range queries on `biometric_readings` |
| **Panic Detection** | `PanicDetectionEvent` emitted by simulator/gateway | `panic_events` table recording detection timestamp, BPM snapshot, confidence, trigger summary |
| **SOS Functionality** | 1.5s press-and-hold `ManualSosButton` creating `StressAlert` | `sos_alerts` / `alert_history` persistence + Edge Function dispatch |
| **Emergency Notifications** | `MockAlertNotificationGateway` (in-memory log) | Supabase Edge Function triggering FCM/APNs push or SMS (Twilio) to eligible contacts |
| **User Settings** | `themeModeProvider`, `contactDefaultActiveOnlyProvider` (in-memory) | Persist in `profiles` (or local `shared_preferences` + profile sync) |
| **Device Connection Status** | `WearableStatus` stream in `WearableStateNotifier` | Local hardware state + `wearable_devices.last_connected_at` / `connection_state` sync |

---

## 3. Existing Model Analysis

| Dart Model | Reuse / Changes Needed | Serialization | PostgreSQL Mapping |
| --- | --- | --- | --- |
| `BiometricReading` | **Reuse.** Add optional `id` (`String?`), `deviceId` (`String?`), `spo2Percent` (`double?`) if SpO2 is added. | Add `toJson()` / `fromJson()` | `biometric_readings` |
| `EmergencyContact` | **Reuse.** Add `wearerId` (`String`), optional `contactUserId` (`String?`) for linked contact accounts. | Add `toJson()` / `fromJson()` | `emergency_contacts` |
| `StressAlert` | **Reuse.** Already has `id`, `wearerId`, `triggerSource`, `status`, timestamps, `acknowledgedByContactId`. | Add `toJson()` / `fromJson()` | `sos_alerts` / `alert_history` |
| `WearableStatus` | **Reuse.** Maps device metadata (`deviceId`, `deviceName`, `transportType`, `lastConnectedAt`, `batteryPercent`). | Add `toJson()` / `fromJson()` | `wearable_devices` |
| `PanicDetectionEvent` | **Reuse.** Add `wearerId` (`String?`), `deviceId` (`String?`). | Add `toJson()` / `fromJson()` | `panic_events` |
| `HardwareTelemetryPacket` | **Reuse as-is** for ESP32 -> Flutter ingestion (`fromJson` already exists). | Already has `fromJson()` | Maps to `biometric_readings` + `panic_events` |
| `UserRole` | **Reuse** (`wearer`, `emergencyContact`). | Enum `.name` serialization | `profiles.role` |

---

## 4. Proposed Supabase Database Architecture

### 4.1 Tables

1. **`profiles`**
   - `id` (`uuid`, PK, FK -> `auth.users.id` ON DELETE CASCADE)
   - `full_name` (`text`, NOT NULL)
   - `role` (`text`, NOT NULL, CHECK `role IN ('wearer', 'emergency_contact')`)
   - `phone_number` (`text`)
   - `theme_mode` (`text`, DEFAULT `'system'`)
   - `created_at` (`timestamptz`, DEFAULT `now()`), `updated_at` (`timestamptz`, DEFAULT `now()`)

2. **`emergency_contacts`**
   - `id` (`uuid`, PK, DEFAULT `gen_random_uuid()`)
   - `wearer_id` (`uuid`, NOT NULL, FK -> `profiles.id` ON DELETE CASCADE)
   - `contact_user_id` (`uuid`, NULLABLE, FK -> `profiles.id` ON DELETE SET NULL)
   - `name` (`text`, NOT NULL), `phone_number` (`text`, NOT NULL), `relationship` (`text`, NOT NULL)
   - `priority_order` (`int`, NOT NULL, DEFAULT `1`, CHECK `priority_order >= 1`)
   - `is_primary` (`boolean`, NOT NULL, DEFAULT `false`)
   - `can_receive_manual_sos` (`boolean`, NOT NULL, DEFAULT `true`)
   - `can_receive_confirmed_alerts` (`boolean`, NOT NULL, DEFAULT `true`)
   - `can_receive_automatic_panic_alerts` (`boolean`, NOT NULL, DEFAULT `true`)
   - `created_at` (`timestamptz`, DEFAULT `now()`)
   - **Index:** `(wearer_id, priority_order)`

3. **`wearable_devices`**
   - `id` (`uuid`, PK, DEFAULT `gen_random_uuid()`)
   - `wearer_id` (`uuid`, NOT NULL, FK -> `profiles.id` ON DELETE CASCADE)
   - `hardware_device_id` (`text`, NOT NULL, UNIQUE per wearer)
   - `device_name` (`text`, NOT NULL)
   - `transport_type` (`text`, NOT NULL)
   - `battery_percent` (`int`, CHECK `battery_percent BETWEEN 0 AND 100`)
   - `last_connected_at` (`timestamptz`)
   - `is_active` (`boolean`, NOT NULL, DEFAULT `true`)
   - **Index:** `(wearer_id, is_active)`

4. **`biometric_readings`**
   - `id` (`bigint`, PK, GENERATED ALWAYS AS IDENTITY)
   - `wearer_id` (`uuid`, NOT NULL, FK -> `profiles.id` ON DELETE CASCADE)
   - `device_id` (`uuid`, NULLABLE, FK -> `wearable_devices.id` ON DELETE SET NULL)
   - `recorded_at` (`timestamptz`, NOT NULL)
   - `heart_rate_bpm` (`int`, NOT NULL, CHECK `heart_rate_bpm >= 0`)
   - `spo2_percent` (`double precision`, NULLABLE)
   - `hrv_ms` (`double precision`, NULLABLE)
   - `gsr_microsiemens` (`double precision`, NULLABLE)
   - `skin_temp_celsius` (`double precision`, NULLABLE)
   - `stress_score` (`double precision`, NOT NULL, CHECK `stress_score BETWEEN 0 AND 100`)
   - `stress_level` (`text`, NOT NULL)
   - `signal_quality` (`double precision`, NOT NULL, DEFAULT `1.0`)
   - `is_simulated` (`boolean`, NOT NULL, DEFAULT `false`)
   - **Index:** `(wearer_id, recorded_at DESC)`

5. **`panic_events`**
   - `id` (`uuid`, PK, DEFAULT `gen_random_uuid()`)
   - `wearer_id` (`uuid`, NOT NULL, FK -> `profiles.id` ON DELETE CASCADE)
   - `device_id` (`uuid`, NULLABLE, FK -> `wearable_devices.id` ON DELETE SET NULL)
   - `detected_at` (`timestamptz`, NOT NULL)
   - `trigger_summary` (`text`, NOT NULL)
   - `heart_rate_snapshot_bpm` (`int`, NOT NULL)
   - `confidence_score` (`double precision`, CHECK `confidence_score BETWEEN 0 AND 1`)
   - `was_auto_alert_triggered` (`boolean`, NOT NULL, DEFAULT `false`)
   - `is_simulated` (`boolean`, NOT NULL, DEFAULT `false`)
   - **Index:** `(wearer_id, detected_at DESC)`

6. **`sos_alerts`**
   - `id` (`uuid`, PK, DEFAULT `gen_random_uuid()`)
   - `wearer_id` (`uuid`, NOT NULL, FK -> `profiles.id` ON DELETE CASCADE)
   - `panic_event_id` (`uuid`, NULLABLE, FK -> `panic_events.id` ON DELETE SET NULL)
   - `trigger_source` (`text`, NOT NULL)
   - `status` (`text`, NOT NULL)
   - `requires_confirmation` (`boolean`, NOT NULL, DEFAULT `false`)
   - `heart_rate_snapshot_bpm` (`int`, NULLABLE)
   - `note` (`text`, NULLABLE)
   - `created_at` (`timestamptz`, NOT NULL, DEFAULT `now()`)
   - `dispatched_at` (`timestamptz`, NULLABLE)
   - `acknowledged_at` (`timestamptz`, NULLABLE)
   - `acknowledged_by_contact_id` (`uuid`, NULLABLE, FK -> `emergency_contacts.id` ON DELETE SET NULL)
   - `resolved_at` (`timestamptz`, NULLABLE)
   - `is_simulated` (`boolean`, NOT NULL, DEFAULT `false`)
   - **Index:** `(wearer_id, created_at DESC)`, `(status)`

7. **`alert_history`** (immutable audit/delivery log)
   - `id` (`bigint`, PK, GENERATED ALWAYS AS IDENTITY)
   - `alert_id` (`uuid`, NOT NULL, FK -> `sos_alerts.id` ON DELETE CASCADE)
   - `actor_id` (`uuid`, NULLABLE, FK -> `profiles.id` ON DELETE SET NULL)
   - `event_type` (`text`, NOT NULL) — e.g., `created`, `dispatched`, `notification_sent`, `acknowledged`, `resolved`
   - `details` (`jsonb`, DEFAULT `'{}'::jsonb`)
   - `created_at` (`timestamptz`, NOT NULL, DEFAULT `now()`)
   - **Index:** `(alert_id, created_at ASC)`

### 4.2 Row Level Security (RLS) Strategy
- Enable RLS on **all 7 tables**.
- **Wearer isolation:** `auth.uid() = wearer_id` (or `auth.uid() = id` on `profiles`) for `SELECT`, `INSERT`, `UPDATE`, `DELETE`.
- **Emergency Contact read/acknowledge:** Contacts with `contact_user_id = auth.uid()` can `SELECT` linked `sos_alerts`, `alert_history`, and latest `biometric_readings` for their assigned `wearer_id`, and `UPDATE` `sos_alerts` (`status`, `acknowledged_at`, `acknowledged_by_contact_id`, `resolved_at`) only when linked in `emergency_contacts`.

### 4.3 Operations Requiring Edge Functions
- **Alert Notification Dispatch:** Sending push notifications (FCM/APNs) or SMS (Twilio) to eligible `emergency_contacts` when `sos_alerts` are inserted/dispatched.
- **Contact Linking / Verification:** Inviting or linking an `emergency_contact` to a `profiles` account without exposing arbitrary user records.
- **Telemetry Retention / Aggregation:** Scheduled cleanup or downsampling of old `biometric_readings`.

---

## 5. Flutter Integration Plan

1. **Riverpod Providers (`lib/app/di/app_providers.dart`):**
   - Add `supabaseClientProvider` and `authStateProvider` (`StreamProvider<AuthState>`).
   - Keep `wearableRepositoryProvider`, `alertRepositoryProvider`, and `emergencyContactRepositoryProvider` typed to their existing abstract interfaces (`WearableTelemetryRepository`, `AlertRepository`, `EmergencyContactRepository`).
   - Swap implementations via provider overrides or environment flags while keeping `MockWearableSimulator` as the offline/simulation fallback.
2. **Repositories (`lib/data/repositories/`):**
   - Implement `SupabaseAlertRepository`, `SupabaseEmergencyContactRepository`, and `SupabaseWearableTelemetryRepository` (wrapping local `WearableHardwareGateway` / `MockWearableSimulator` + batching readings to `biometric_readings`).
3. **Navigation (`lib/app/router/app_router.dart`):**
   - Gate `initialRoute` on `authStateProvider` (unauthenticated -> `OnboardingScreen` / Login; authenticated -> `RoleSelectionScreen` or role home based on `profiles.role`).
4. **Hardware Gateway & Simulator:**
   - `WearableHardwareGateway` and `MockWearableSimulator` remain unchanged; Supabase acts as the persistence, auth, and notification layer above them.

---

## 6. Security & Scalability

- **No Service-Role Key in Flutter:** Only the Supabase `URL` and `anon` (publishable) key may be bundled in the client; `service_role` keys must live exclusively in Supabase Edge Functions.
- **User Data Isolation:** Enforced at the database layer via PostgreSQL RLS, not solely in client queries.
- **Sensitive Biometric Data:** Enforce TLS in transit, restrict `biometric_readings` access to the wearer and authorized emergency contacts, and avoid logging raw health payloads in client debug logs.
- **Telemetry Storage Growth:** Batch/downsample `biometric_readings` writes (e.g., every 5–10s or on significant change) rather than writing every 1s tick, and plan a retention policy (e.g., 30–90 days raw).
- **Notification Security:** Perform all third-party SMS/Push API calls inside authenticated Edge Functions.

---

## 7. Development Roadmap & Outstanding Decisions

1. **Roadmap:**
   - Phase 3.1: Add `supabase_flutter` dependency and environment config (`--dart-define`).
   - Phase 3.2: Create Supabase project, apply SQL schema + RLS policies.
   - Phase 3.3: Implement Auth flow + `profiles` sync.
   - Phase 3.4: Implement `SupabaseEmergencyContactRepository` & `SupabaseAlertRepository`.
   - Phase 3.5: Implement `SupabaseWearableTelemetryRepository` (batched writes) + Edge Function for notifications.
2. **Outstanding Decisions:**
   - Confirm authentication method (Email/Password vs. Phone OTP vs. Magic Link).
   - Confirm whether Emergency Contacts will have their own authenticated accounts (`contact_user_id`) or receive SMS/push-only alerts.
   - Confirm whether SpO2 (`spo2_percent`) will be supported by the target ESP32 sensor hardware.
   - Confirm `biometric_readings` sampling/retention policy.
