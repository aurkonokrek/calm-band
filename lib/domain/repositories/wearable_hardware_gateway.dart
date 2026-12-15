import '../entities/hardware_telemetry_packet.dart';

/// Transport-agnostic hardware connection lifecycle phases for ESP32 integration.
enum HardwareConnectionPhase {
  idle,
  scanning,
  connecting,
  connected,
  reconnecting,
  timeout,
  disconnected,
  unavailable,
}

/// Discovered wearable hardware descriptor returned during device scanning.
class WearableHardwareDevice {
  const WearableHardwareDevice({
    required this.deviceId,
    required this.deviceName,
    this.signalStrengthRssi,
    this.protocolHint,
  });

  final String deviceId;
  final String deviceName;
  final int? signalStrengthRssi;
  final String? protocolHint;
}

/// Transport-agnostic gateway contract for future ESP32 hardware integration
/// (BLE, Wi-Fi WebSocket, or serial) without coupling UI or Riverpod state
/// to any specific communication library.
abstract interface class WearableHardwareGateway {
  HardwareConnectionPhase get currentPhase;

  Stream<HardwareConnectionPhase> watchConnectionPhase();

  Stream<List<WearableHardwareDevice>> scanForDevices({
    Duration timeout = const Duration(seconds: 10),
  });

  Future<void> connect(
    String deviceId, {
    Duration timeout = const Duration(seconds: 10),
  });

  Future<void> disconnect();

  Stream<HardwareTelemetryPacket> watchTelemetryPackets();

  /// Emits when a physical SOS button on the ESP32 is held/activated.
  Stream<DateTime> watchHardwareSosTriggers();

  void dispose();
}
