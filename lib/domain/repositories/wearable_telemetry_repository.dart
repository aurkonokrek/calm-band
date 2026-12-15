import '../entities/biometric_reading.dart';
import '../entities/panic_detection_event.dart';
import '../entities/wearable_status.dart';

/// Transport-agnostic contract for wearable heart-rate telemetry,
/// connection/pairing lifecycle, and possible panic-episode detection events.
///
/// Phase 2 uses [WearableTelemetryRepositoryImpl] backed by
/// [MockWearableSimulator]. Future ESP32 hardware adapters implement this same
/// contract without changing UI or Riverpod state management.
abstract interface class WearableTelemetryRepository {
  WearableStatus get currentStatus;

  BiometricReading get latestReading;

  List<BiometricReading> buildInitialHistory({int count = 12});

  Stream<WearableStatus> watchStatus();

  Stream<BiometricReading> watchReadings();

  Stream<PanicDetectionEvent> watchDetectionEvents();

  void setScenario(WearableSimulationScenario scenario);

  void toggleConnection();

  void pairSimulatedDevice({
    required String deviceName,
    required String deviceId,
  });

  void disconnectDevice();

  void reconnectDevice();

  PanicDetectionEvent triggerSimulatedPanicDetection();

  void dispose();
}
