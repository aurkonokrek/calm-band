# ESP32 Hardware Integration Guide

Comprehensive handoff and integration guide for connecting physical ESP32 wearable hardware and biometric sensors to the **Wearable Stress Alert** Flutter application.

> **Current Integration Status:** Physical ESP32 communication (BLE, Wi-Fi, or serial), physical sensor drivers, and real remote push/SMS notifications are **not yet implemented or tested**. All telemetry, device pairing, and alert delivery in the current build are simulated locally inside the app.

---

## 1. Project & Integration Overview

The **Wearable Stress Alert** Flutter application provides complete UI, state management, alert lifecycle, and transport-agnostic hardware contracts. The hardware team's responsibility is to confirm the physical ESP32 board, sensors, and communication protocol, implement the firmware, and connect a transport adapter (`WearableHardwareGateway`) to the existing Flutter repository abstraction (`WearableTelemetryRepository`).

**Core Safety & Clinical Principles (Must Be Preserved):**
- **High heart rate alone is never proof of a panic attack or a medical diagnosis.** Physiological readings (`BiometricReading`) are kept strictly separate from panic detection events (`PanicDetectionEvent`) and emergency alerts (`StressAlert`).
- **Acknowledging an alert does not contact emergency services.** In-app alert lifecycle actions update local state only until remote delivery is separately integrated.

---

## 2. What Is Already Implemented in Flutter

- **Transport-Agnostic Telemetry Contract**: `WearableTelemetryRepository` (`lib/domain/repositories/wearable_telemetry_repository.dart`)
- **Hardware Gateway Contract**: `WearableHardwareGateway`, `WearableHardwareDevice`, and `HardwareConnectionPhase` (`lib/domain/repositories/wearable_hardware_gateway.dart`)
- **Telemetry Packet Contract**: `HardwareTelemetryPacket` (`lib/domain/entities/hardware_telemetry_packet.dart`) with `fromJson`, `toJson`, `toBiometricReading()`, and `toPanicDetectionEvent()`
- **Domain Entities**:
  - `BiometricReading` & `PhysiologicalStressLevel` (`lib/domain/entities/biometric_reading.dart`)
  - `PanicDetectionEvent` (`lib/domain/entities/panic_detection_event.dart`)
  - `WearableStatus`, `WearableConnectionState`, `WearableSimulationScenario` (`lib/domain/entities/wearable_status.dart`)
- **Configuration**: `DetectionConfig`, `WearableTransportType`, `AlertDeliveryChannel` (`lib/core/constants/detection_config.dart`)
- **Riverpod Dependency Injection**: `wearableRepositoryProvider`, `WearableStateNotifier`, `wearableStateProvider`, `alertsProvider` (`lib/app/di/app_providers.dart`)
- **UI Workflows**: Wearer Monitor, Wearer Alerts (6 filters), Wearer Contacts, Wearer Settings, Simulated Device Pairing (`lib/features/wearer_dashboard/presentation/screens/device_pairing_screen.dart`), Device Management (`lib/features/wearer_dashboard/presentation/screens/device_management_screen.dart`), and Emergency Contact Workspace.

---

## 3. What Is Currently Simulated & Still Needs Hardware Integration

| Area | Current Simulated Implementation | Needed for Real Hardware |
| --- | --- | --- |
| **Telemetry Source** | `MockWearableSimulator` (`lib/data/datasources/mock/mock_wearable_simulator.dart`) | Real ESP32 transport adapter implementing `WearableHardwareGateway` |
| **Repository** | `WearableTelemetryRepositoryImpl` (`lib/data/repositories/wearable_telemetry_repository_impl.dart`) | Hardware-backed `WearableTelemetryRepository` consuming `WearableHardwareGateway` |
| **Device Scan & Pairing** | Hardcoded candidates in `DevicePairingScreen` | Real scan/connect/pair calls via `WearableHardwareGateway` |
| **Transport & Protocol** | `WearableTransportType.simulated` | Confirm BLE vs. Wi-Fi (or other) and add platform permissions & transport package |
| **Secondary Sensors** | `supportsHrv: false`, `supportsGsr: false`, `supportsSkinTemp: false` | Enable flags in `DetectionConfig` only if physical sensors are wired |
| **Notifications** | `MockAlertNotificationGateway` (`lib/data/services/mock_alert_notification_gateway.dart`) | Remote push/SMS service (separate backend integration phase) |

---

## 4. Hardware Team Responsibilities & Decisions to Confirm

**Protocol & Hardware Decisions Required Before Implementing Transport Code:**
1. **Confirm Communication Protocol**: Agree on **BLE** (GATT service/characteristic UUIDs, notify vs. read) or **Wi-Fi** (WebSocket, local HTTP, or MQTT) — neither is assumed by the Flutter codebase yet.
2. **Confirm ESP32 Board & Sensor Hardware**: Specify the exact ESP32 board and attached biometric sensors (e.g., heart-rate sensor, optional HRV/GSR/skin temperature, optional battery ADC, optional physical SOS button).
3. **Confirm Payload Framing & Sampling Rate**: Confirm JSON vs. binary framing (if binary, decode into `HardwareTelemetryPacket` in the Flutter gateway) and confirm sampling interval (default `1s` in `DetectionConfig.samplingInterval`).
4. **Confirm Panic Detection Ownership**: Decide whether `panicPatternDetected` is computed on the ESP32 firmware or by an app-side detector, ensuring elevated heart rate alone never triggers panic detection.
5. **Implement Firmware & Platform Permissions**: Write ESP32 firmware matching the packet contract and add only the required Android/iOS permissions for the chosen transport (e.g., `android/app/src/main/AndroidManifest.xml`).

---

## 5. System Architecture & Data Flow

```text
ESP32 Hardware (Firmware + Sensors)
        │  (Confirmed Transport: BLE / Wi-Fi / etc.)
        ▼
WearableHardwareGateway implementation (lib/data/datasources/...)
        │  emits HardwareTelemetryPacket, HardwareConnectionPhase, SOS DateTime
        ▼
Hardware WearableTelemetryRepository (implements WearableTelemetryRepository)
        │  maps to BiometricReading, WearableStatus, PanicDetectionEvent
        ▼
wearableRepositoryProvider (lib/app/di/app_providers.dart)
        ├──► WearableStateNotifier (wearableStateProvider) ──► Wearer & Contact UI
        └──► _onPanicDetected ──► AlertsNotifier (alertsProvider) ──► Alert Lifecycle
```

- **Fallback Preservation**: Keep `MockWearableSimulator` and `WearableTelemetryRepositoryImpl` intact so demo/simulator mode and all existing tests continue to work when no physical hardware is connected.

---

## 6. Existing Flutter Interfaces & Exact File Locations

| Symbol | File Path | Role |
| --- | --- | --- |
| `WearableTelemetryRepository` | `lib/domain/repositories/wearable_telemetry_repository.dart` | Main repository contract consumed by `WearableStateNotifier` |
| `WearableHardwareGateway` | `lib/domain/repositories/wearable_hardware_gateway.dart` | Low-level transport contract (`scanForDevices`, `connect`, `disconnect`, streams) |
| `WearableHardwareDevice` | `lib/domain/repositories/wearable_hardware_gateway.dart` | Discovered device descriptor (`deviceId`, `deviceName`, `signalStrengthRssi`, `protocolHint`) |
| `HardwareConnectionPhase` | `lib/domain/repositories/wearable_hardware_gateway.dart` | Connection lifecycle enum (`idle`, `scanning`, `connecting`, `connected`, `reconnecting`, `timeout`, `disconnected`, `unavailable`) |
| `HardwareTelemetryPacket` | `lib/domain/entities/hardware_telemetry_packet.dart` | JSON packet parser & mapper to `BiometricReading` / `PanicDetectionEvent` |
| `BiometricReading` | `lib/domain/entities/biometric_reading.dart` | Domain physiological reading entity |
| `PanicDetectionEvent` | `lib/domain/entities/panic_detection_event.dart` | Domain possible-panic detection entity |
| `WearableStatus` | `lib/domain/entities/wearable_status.dart` | Device status entity (`deviceName`, `deviceId`, `lastConnectedAt`, `batteryPercent`, `signalQuality`, `connectionState`, `transportType`, `scenario`, `isSimulated`) |
| `DetectionConfig` | `lib/core/constants/detection_config.dart` | Sampling, cooldown, SOS hold duration, and sensor capability flags |
| `wearableRepositoryProvider` | `lib/app/di/app_providers.dart` | Riverpod provider supplying `WearableTelemetryRepository` |
| `WearableTelemetryRepositoryImpl` | `lib/data/repositories/wearable_telemetry_repository_impl.dart` | Current mock-backed implementation |
| `MockWearableSimulator` | `lib/data/datasources/mock/mock_wearable_simulator.dart` | Local simulator fallback |

---

## 7. Expected Telemetry JSON Format & Validation

Packets decoded by `HardwareTelemetryPacket.fromJson(Map<String, dynamic> json)` follow this structure:

```json
{
  "deviceId": "ESP32-PM-01",
  "heartRateBpm": 82,
  "timestamp": "2026-12-15T10:30:00Z",
  "signalQuality": 0.95,
  "hrvMs": 42.5,
  "gsrMicrosiemens": 3.1,
  "skinTempCelsius": 36.4,
  "batteryPercent": 87,
  "panicPatternDetected": false,
  "panicConfidence": null,
  "manualSosPressed": false
}
```

### Field Reference & Validation Rules

| Field | Dart Type | Unit | Required | Validation / Fallback in `HardwareTelemetryPacket` |
| --- | --- | --- | --- | --- |
| `deviceId` | `String` | — | Recommended | Defaults to `"ESP32-UNKNOWN"` if missing or blank. |
| `heartRateBpm` | `int` | BPM | **Yes** | Must be a `num >= 0` (rounded to `int`). Throws `FormatException` if missing or negative. |
| `timestamp` | `DateTime` | ISO-8601 | Optional | Parsed via `DateTime.tryParse`; falls back to `DateTime.now()` if omitted (e.g., MCU without RTC). |
| `signalQuality` | `double` | `0.0–1.0` | Optional | Defaults to `1.0`; clamped to `[0.0, 1.0]`. |
| `hrvMs` | `double?` | ms | Optional | `null` if omitted/unsupported. |
| `gsrMicrosiemens` | `double?` | uS | Optional | `null` if omitted/unsupported. |
| `skinTempCelsius` | `double?` | deg C | Optional | `null` if omitted/unsupported. |
| `batteryPercent` | `int?` | `0–100` | Optional | `null` if omitted/unsupported; clamped to `[0, 100]` when present. |
| `panicPatternDetected` | `bool` | — | Optional | Defaults to `false`. Must **not** be set from high `heartRateBpm` alone. |
| `panicConfidence` | `double?` | `0.0–1.0` | Optional | `null` if omitted/uncalibrated; clamped to `[0.0, 1.0]` when present. |
| `manualSosPressed` | `bool` | — | Optional | Defaults to `false`. |

---

## 8. Device Discovery, Pairing, Connection & Error Lifecycle

`WearableHardwareGateway` exposes:
- `Stream<List<WearableHardwareDevice>> scanForDevices({Duration timeout = const Duration(seconds: 10)})`
- `Future<void> connect(String deviceId, {Duration timeout = const Duration(seconds: 10)})`
- `Future<void> disconnect()`
- `Stream<HardwareConnectionPhase> watchConnectionPhase()`

Map `HardwareConnectionPhase` to user-visible states and error recovery:
- `idle` -> Ready to scan.
- `scanning` -> Searching for nearby devices; transition to `timeout` if no devices respond within `timeout`.
- `connecting` -> Establishing link to `deviceId`.
- `connected` -> Active telemetry stream; update `WearableStatus.lastConnectedAt` and `isSimulated: false`.
- `reconnecting` -> Transient link drop recovery; surface status without clearing history.
- `timeout` / `disconnected` -> Stop streaming (`signalQuality: 0.0`), preserve last known `lastConnectedAt`, and allow retry/reconnect.
- `unavailable` -> Hardware adapter off or OS permissions missing; guide user to enable permissions/radio.

---

## 9. Step-by-Step: Implementing the Hardware Gateway

1. **Create a Gateway Class** (e.g., `lib/data/datasources/hardware/esp32_hardware_gateway.dart`) implementing `WearableHardwareGateway`:
   - Manage `HardwareConnectionPhase` in a broadcast `StreamController`.
   - Implement `scanForDevices(timeout: ...)` emitting `List<WearableHardwareDevice>`.
   - Implement `connect(deviceId, timeout: ...)` and `disconnect()`.
   - Parse incoming ESP32 payloads into `HardwareTelemetryPacket.fromJson(...)` and emit on `watchTelemetryPackets()`.
   - Emit `DateTime` on `watchHardwareSosTriggers()` whenever `packet.manualSosPressed == true` (debounced so one physical hold creates one SOS trigger).
   - Cleanly close all `StreamController`s and transport subscriptions in `dispose()`.

---

## 10. Connecting Real Telemetry to `WearableTelemetryRepository`

Create a hardware-backed repository (e.g., `lib/data/repositories/hardware_wearable_telemetry_repository.dart`) implementing `WearableTelemetryRepository`:
- `watchStatus()` / `currentStatus`: Map `HardwareConnectionPhase` and latest `batteryPercent` / `signalQuality` into `WearableStatus` with `isSimulated: false`.
- `watchReadings()` / `latestReading`: Map each `HardwareTelemetryPacket` using `packet.toBiometricReading()`.
- `watchDetectionEvents()`: Emit `packet.toPanicDetectionEvent()` only when non-null (`panicPatternDetected == true`).
- `buildInitialHistory({int count = 12})`: Return buffered real readings (or empty list until first samples arrive—never invent historical BPMs).
- `toggleConnection()` / `disconnectDevice()` / `reconnectDevice()`: Delegate to `WearableHardwareGateway.disconnect()` / `connect(...)`.
- `setScenario(...)` / `triggerSimulatedPanicDetection()`: No-op or clearly separated from live hardware mode.

---

## 11. Replacing the Mock Repository via `wearableRepositoryProvider`

In `lib/app/di/app_providers.dart`:
- `wearableRepositoryProvider` is typed as `Provider<WearableTelemetryRepository>`.
- Keep `MockWearableSimulator` + `WearableTelemetryRepositoryImpl` as the default fallback when running in simulated mode (e.g., controlled by `DetectionConfig.transportType == WearableTransportType.simulated` or an override).
- When `DetectionConfig.transportType` is a real transport (e.g., `WearableTransportType.blePending` / `wifiPending`), return your `HardwareWearableTelemetryRepository` from `wearableRepositoryProvider`.
- To route physical SOS button presses (`watchHardwareSosTriggers()`), subscribe in the provider or notifier and invoke `alertsProvider.notifier.triggerManualSos(latestReading: currentReading, note: 'Physical wearable SOS triggered')`.

---

## 12. Mapping Hardware Telemetry to Application Entities

- **To `BiometricReading`**: Call `packet.toBiometricReading(sourceLabel: 'ESP32 Wearable')`. This sets `isSimulated: false`, populates optional `hrvMs`, `gsrMicrosiemens`, `skinTempCelsius`, derives `stressScore` (`0.0–100.0`) and `stressLevel` (`PhysiologicalStressLevel`).
- **To `PanicDetectionEvent`**: Call `packet.toPanicDetectionEvent()`. Returns `null` when `panicPatternDetected == false`, ensuring high heart rate alone never triggers an alert.
- **To `WearableStatus`**: Populate `deviceName`, `deviceId`, `lastConnectedAt`, `batteryPercent` (when supported), `signalQuality`, `connectionState`, `transportType`, and `isSimulated: false`.

---

## 13. Panic Detection & Physical SOS Integration Requirements

- **Automatic Panic Detection**: Triggered only by an explicit `PanicDetectionEvent` (e.g., `packet.panicPatternDetected == true`), which `WearableStateNotifier` forwards to `_onPanicDetected` -> `AlertsNotifier.handleAutomaticPanicDetection(event)`.
- **Physical SOS**: Must require an intentional press-and-hold on the wearable hardware (matching the app's `DetectionConfig.sosHoldDuration`, default `1.5s`) and debounce repeated packets before calling `AlertsNotifier.triggerManualSos(...)`.
- **Non-Diagnostic Rule**: Never label elevated HR as a confirmed panic attack or medical diagnosis.

---

## 14. Battery, Signal Quality, Unsupported Sensors & Missing Data

- **Unsupported Sensors**: Keep `DetectionConfig.supportsHrv`, `supportsGsr`, and `supportsSkinTemp` set to `false` unless those sensors are physically connected. Omit `hrvMs`, `gsrMicrosiemens`, and `skinTempCelsius` (or send `null`) in JSON—the UI displays `Unavailable` automatically.
- **Battery**: Omit `batteryPercent` (`null`) if no battery monitor is wired; do not send hardcoded fake percentages in hardware mode.
- **Signal Quality**: Send `0.0` when sensor contact is lost so the UI can distinguish poor contact from valid readings.
- **Missing Timestamps**: If the ESP32 lacks an RTC, omit `timestamp`; `HardwareTelemetryPacket.fromJson` safely assigns `DateTime.now()`.

---

## 15. Testing Procedures

1. **Unit Tests (Packet & Mapping)**:
   - Run existing contract tests: `flutter test test/domain/entities/hardware_telemetry_packet_test.dart`.
   - Add unit tests for any new gateway parser (valid packets, missing optional fields, malformed/negative HR rejection, `manualSosPressed` debouncing).
2. **Full Regression Suite**:
   - Run `flutter analyze` (must report 0 issues).
   - Run `flutter test` (with `NO_PROXY=127.0.0.1,localhost` if behind a local proxy) to verify simulator fallback and all UI workflows remain green.
3. **Physical Hardware Verification (On Device)**:
   - Verify scan, pair, disconnect, reconnect, timeout, and permission-denied (`unavailable`) states on a physical Android/iOS device.
   - Verify elevated HR alone does **not** emit a `PanicDetectionEvent` or `StressAlert`.
   - Verify physical SOS button hold triggers a `Manual SOS` alert and propagates to Emergency Contact.

---

## 16. Troubleshooting Common Integration Problems

| Symptom | Likely Cause | Resolution |
| --- | --- | --- |
| `FormatException: Invalid or missing heartRateBpm` | Payload missing `heartRateBpm` or sending negative/string value | Ensure `heartRateBpm` is a non-negative JSON number (`int`). |
| Scan returns empty or `unavailable` | Missing OS permissions or radio disabled | Add required platform permissions and emit `HardwareConnectionPhase.unavailable` when permissions/radio are missing. |
| Repeated duplicate SOS alerts from one button press | Firmware sends `manualSosPressed: true` on every 1 Hz packet while held | Send `manualSosPressed: true` as a single rising-edge event after hold completion, and debounce in the gateway. |
| Elevated HR triggers false panic alerts | Firmware/adapter sets `panicPatternDetected: true` from HR threshold alone | Decouple `panicPatternDetected` from simple HR thresholds. |
| `flutter test` fails with WebSocket 403 on Windows | Local HTTP proxy intercepts `127.0.0.1` | Set `$env:NO_PROXY = "127.0.0.1,localhost"` before running `flutter test`. |

---

## 17. Final Hardware Integration Acceptance Checklist

- [ ] Communication protocol (BLE / Wi-Fi / other) confirmed and documented.
- [ ] ESP32 board, heart-rate sensor, and optional secondary sensor capabilities confirmed.
- [ ] `WearableHardwareGateway` implemented and handles `scanning`, `connecting`, `connected`, `reconnecting`, `timeout`, `disconnected`, and `unavailable`.
- [ ] `HardwareTelemetryPacket.fromJson` parses real ESP32 packets with zero `FormatException`s on valid data.
- [ ] Unsupported sensors report `null` / `Unavailable` (no invented values).
- [ ] Elevated heart rate alone verified **not** to trigger `PanicDetectionEvent` or `StressAlert`.
- [ ] Physical SOS (if present) debounced and routed to `AlertsNotifier.triggerManualSos`.
- [ ] `MockWearableSimulator` fallback preserved for simulator/demo mode.
- [ ] `flutter analyze` and `flutter test` pass with 0 errors.
