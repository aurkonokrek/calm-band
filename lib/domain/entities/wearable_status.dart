import '../../core/constants/detection_config.dart';

/// Transport-agnostic connection status for the wearable sensor source.
enum WearableConnectionState {
  simulatedConnected(label: 'Simulated Connected'),
  paused(label: 'Simulation Paused'),
  disconnected(label: 'Disconnected');

  const WearableConnectionState({required this.label});

  final String label;
}

/// Interactive Phase 2 simulation scenarios demonstrating separation between
/// elevated heart rate and possible panic-episode detection.
enum WearableSimulationScenario {
  resting(
    label: 'Resting Baseline',
    description: 'Typical resting heart rate (68–76 BPM). No panic pattern.',
  ),
  elevatedNonPanic(
    label: 'Elevated HR (Non-Panic)',
    description:
        'Elevated heart rate (118–132 BPM) without panic detection. Demonstrates that high HR alone never triggers an alert.',
  ),
  panicPattern(
    label: 'Possible Panic Pattern',
    description:
        'Simulated panic-episode condition pairing elevated HR with an explicit detection event.',
  );

  const WearableSimulationScenario({
    required this.label,
    required this.description,
  });

  final String label;
  final String description;
}

/// Immutable status snapshot of the wearable hardware or simulator.
class WearableStatus {
  const WearableStatus({
    required this.deviceName,
    required this.connectionState,
    required this.transportType,
    required this.scenario,
    this.deviceId,
    this.lastConnectedAt,
    this.batteryPercent = 88,
    this.signalQuality = 0.96,
    this.isSimulated = true,
  });

  final String deviceName;
  final WearableConnectionState connectionState;
  final WearableTransportType transportType;
  final WearableSimulationScenario scenario;
  final String? deviceId;
  final DateTime? lastConnectedAt;
  final int batteryPercent;
  final double signalQuality;
  final bool isSimulated;

  bool get isStreaming =>
      connectionState == WearableConnectionState.simulatedConnected;

  WearableStatus copyWith({
    String? deviceName,
    WearableConnectionState? connectionState,
    WearableTransportType? transportType,
    WearableSimulationScenario? scenario,
    String? deviceId,
    DateTime? lastConnectedAt,
    int? batteryPercent,
    double? signalQuality,
    bool? isSimulated,
  }) {
    return WearableStatus(
      deviceName: deviceName ?? this.deviceName,
      connectionState: connectionState ?? this.connectionState,
      transportType: transportType ?? this.transportType,
      scenario: scenario ?? this.scenario,
      deviceId: deviceId ?? this.deviceId,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      signalQuality: signalQuality ?? this.signalQuality,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }
}
