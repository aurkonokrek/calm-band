import 'dart:async';
import 'dart:math';

import '../../../core/constants/detection_config.dart';
import '../../../domain/entities/biometric_reading.dart';
import '../../../domain/entities/panic_detection_event.dart';
import '../../../domain/entities/wearable_status.dart';

/// Local-only simulator generating ESP32 heart-rate telemetry and explicit
/// simulated possible-panic detection events.
///
/// Transport-agnostic: exposes streams without assuming BLE or Wi-Fi.
class MockWearableSimulator {
  MockWearableSimulator({
    required DetectionConfig config,
    bool startPeriodicStream = true,
  }) : _config = config,
       _status = WearableStatus(
         deviceName: 'ESP32 PanicMonitor (Simulated)',
         deviceId: 'SIM-ESP32-01',
         lastConnectedAt: DateTime.now(),
         connectionState: WearableConnectionState.simulatedConnected,
         transportType: config.transportType,
         scenario: WearableSimulationScenario.resting,
       ) {
    _latestReading = _buildReading(
      scenario: _status.scenario,
      now: DateTime.now(),
    );
    if (startPeriodicStream) {
      _startTimer();
    }
  }

  final DetectionConfig _config;
  final Random _random = Random(42);

  final StreamController<WearableStatus> _statusController =
      StreamController<WearableStatus>.broadcast();
  final StreamController<BiometricReading> _readingController =
      StreamController<BiometricReading>.broadcast();
  final StreamController<PanicDetectionEvent> _detectionController =
      StreamController<PanicDetectionEvent>.broadcast();

  WearableStatus _status;
  late BiometricReading _latestReading;
  Timer? _timer;
  int _eventSequence = 0;
  bool _disposed = false;

  WearableStatus get currentStatus => _status;
  BiometricReading get latestReading => _latestReading;

  Stream<WearableStatus> watchStatus() => _statusController.stream;
  Stream<BiometricReading> watchReadings() => _readingController.stream;
  Stream<PanicDetectionEvent> watchDetectionEvents() =>
      _detectionController.stream;

  /// Generates a brief initial reading history for immediate chart rendering.
  List<BiometricReading> buildInitialHistory({int count = 12}) {
    final now = DateTime.now();
    return List<BiometricReading>.generate(count, (index) {
      final offset = Duration(seconds: (count - 1 - index) * 2);
      return _buildReading(
        scenario: _status.scenario,
        now: now.subtract(offset),
      );
    });
  }

  void setScenario(WearableSimulationScenario scenario) {
    if (_disposed) return;
    _status = _status.copyWith(scenario: scenario);
    _emitStatus();

    _latestReading = _buildReading(scenario: scenario, now: DateTime.now());
    _emitReading(_latestReading);

    // Only panicPattern emits a simulated detection event; elevatedNonPanic
    // strictly changes physiological HR without triggering any detection event.
    if (scenario == WearableSimulationScenario.panicPattern &&
        _status.isStreaming) {
      _emitDetectionEvent(_latestReading);
    }
  }

  void toggleConnection() {
    if (_disposed) return;
    final nextConnection = _status.isStreaming
        ? WearableConnectionState.paused
        : WearableConnectionState.simulatedConnected;
    _status = _status.copyWith(
      connectionState: nextConnection,
      lastConnectedAt:
          nextConnection == WearableConnectionState.simulatedConnected
          ? DateTime.now()
          : _status.lastConnectedAt,
      signalQuality:
          nextConnection == WearableConnectionState.simulatedConnected
          ? 0.96
          : 0.0,
    );
    _emitStatus();
  }

  void pairSimulatedDevice({
    required String deviceName,
    required String deviceId,
  }) {
    if (_disposed) return;
    _status = _status.copyWith(
      deviceName: deviceName,
      deviceId: deviceId,
      connectionState: WearableConnectionState.simulatedConnected,
      lastConnectedAt: DateTime.now(),
      signalQuality: 0.96,
      isSimulated: true,
    );
    _emitStatus();
  }

  void disconnectDevice() {
    if (_disposed) return;
    _status = _status.copyWith(
      connectionState: WearableConnectionState.disconnected,
      signalQuality: 0.0,
    );
    _emitStatus();
  }

  void reconnectDevice() {
    if (_disposed) return;
    _status = _status.copyWith(
      connectionState: WearableConnectionState.simulatedConnected,
      lastConnectedAt: DateTime.now(),
      signalQuality: 0.96,
    );
    _emitStatus();
  }

  /// Explicitly emits a single simulated possible-panic detection event,
  /// decoupled from raw heart-rate threshold checks.
  PanicDetectionEvent triggerSimulatedPanicDetection() {
    if (_status.connectionState != WearableConnectionState.simulatedConnected) {
      _status = _status.copyWith(
        connectionState: WearableConnectionState.simulatedConnected,
        signalQuality: 0.96,
      );
    }
    _status = _status.copyWith(
      scenario: WearableSimulationScenario.panicPattern,
    );
    _emitStatus();

    final spikeReading = _buildReading(
      scenario: WearableSimulationScenario.panicPattern,
      now: DateTime.now(),
    );
    _latestReading = spikeReading;
    _emitReading(spikeReading);

    return _emitDetectionEvent(spikeReading);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_config.samplingInterval, (_) {
      if (_disposed || !_status.isStreaming) return;
      _latestReading = _buildReading(
        scenario: _status.scenario,
        now: DateTime.now(),
      );
      _emitReading(_latestReading);
    });
  }

  PanicDetectionEvent _emitDetectionEvent(BiometricReading snapshot) {
    _eventSequence += 1;
    final event = PanicDetectionEvent(
      id: 'sim-det-${DateTime.now().microsecondsSinceEpoch}-$_eventSequence',
      detectedAt: snapshot.timestamp,
      triggerSummary: 'Simulated ESP32 possible panic pattern',
      heartRateSnapshotBpm: snapshot.heartRateBpm,
      readingSnapshot: snapshot,
      isSimulated: true,
      wasAutoAlertTriggered: true,
    );
    if (!_disposed && !_detectionController.isClosed) {
      _detectionController.add(event);
    }
    return event;
  }

  BiometricReading _buildReading({
    required WearableSimulationScenario scenario,
    required DateTime now,
  }) {
    final (
      int minBpm,
      int maxBpm,
      double baseScore,
      PhysiologicalStressLevel level,
    ) = switch (scenario) {
      WearableSimulationScenario.resting => (
        68,
        78,
        24.0,
        PhysiologicalStressLevel.low,
      ),
      WearableSimulationScenario.elevatedNonPanic => (
        118,
        134,
        72.0,
        PhysiologicalStressLevel.elevated,
      ),
      WearableSimulationScenario.panicPattern => (
        132,
        148,
        86.0,
        PhysiologicalStressLevel.high,
      ),
    };

    final bpm = minBpm + _random.nextInt(maxBpm - minBpm + 1);
    final jitter = (_random.nextDouble() - 0.5) * 6.0;
    final score = (baseScore + jitter).clamp(0.0, 100.0);

    return BiometricReading(
      timestamp: now,
      heartRateBpm: bpm,
      stressScore: score,
      stressLevel: level,
      signalQuality: _status.signalQuality,
      isSimulated: true,
      sourceLabel: 'Simulated ESP32 Heart-Rate Sensor',
    );
  }

  void _emitStatus() {
    if (!_disposed && !_statusController.isClosed) {
      _statusController.add(_status);
    }
  }

  void _emitReading(BiometricReading reading) {
    if (!_disposed && !_readingController.isClosed) {
      _readingController.add(reading);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _statusController.close();
    _readingController.close();
    _detectionController.close();
  }
}
