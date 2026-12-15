import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/panic_detection_event.dart';
import '../../domain/entities/wearable_status.dart';
import '../../domain/repositories/wearable_telemetry_repository.dart';
import '../datasources/mock/mock_wearable_simulator.dart';

/// Phase 2 simulated implementation of [WearableTelemetryRepository].
class WearableTelemetryRepositoryImpl implements WearableTelemetryRepository {
  WearableTelemetryRepositoryImpl({required this._simulator});

  final MockWearableSimulator _simulator;

  @override
  WearableStatus get currentStatus => _simulator.currentStatus;

  @override
  BiometricReading get latestReading => _simulator.latestReading;

  @override
  List<BiometricReading> buildInitialHistory({int count = 12}) =>
      _simulator.buildInitialHistory(count: count);

  @override
  Stream<WearableStatus> watchStatus() => _simulator.watchStatus();

  @override
  Stream<BiometricReading> watchReadings() => _simulator.watchReadings();

  @override
  Stream<PanicDetectionEvent> watchDetectionEvents() =>
      _simulator.watchDetectionEvents();

  @override
  void setScenario(WearableSimulationScenario scenario) =>
      _simulator.setScenario(scenario);

  @override
  void toggleConnection() => _simulator.toggleConnection();

  @override
  void pairSimulatedDevice({
    required String deviceName,
    required String deviceId,
  }) =>
      _simulator.pairSimulatedDevice(
        deviceName: deviceName,
        deviceId: deviceId,
      );

  @override
  void disconnectDevice() => _simulator.disconnectDevice();

  @override
  void reconnectDevice() => _simulator.reconnectDevice();

  @override
  PanicDetectionEvent triggerSimulatedPanicDetection() =>
      _simulator.triggerSimulatedPanicDetection();

  @override
  void dispose() => _simulator.dispose();
}
