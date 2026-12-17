import 'biometric_reading.dart';
import 'panic_detection_event.dart';

/// Transport-agnostic telemetry packet contract expected from an ESP32
/// wearable (e.g., over BLE GATT notify, WebSocket, or local HTTP/MQTT).
///
/// Separates raw physiological measurements ([heartRateBpm], optional [hrvMs],
/// [gsrMicrosiemens], [skinTempCelsius]) from [panicPatternDetected] and
/// [manualSosPressed] so high heart rate alone never triggers an emergency alert.
class HardwareTelemetryPacket {
  const HardwareTelemetryPacket({
    required this.deviceId,
    required this.heartRateBpm,
    required this.timestamp,
    this.signalQuality = 1.0,
    this.hrvMs,
    this.gsrMicrosiemens,
    this.skinTempCelsius,
    this.batteryPercent,
    this.panicPatternDetected = false,
    this.panicConfidence,
    this.manualSosPressed = false,
  }) : assert(heartRateBpm >= 0, 'heartRateBpm cannot be negative'),
       assert(
         signalQuality >= 0.0 && signalQuality <= 1.0,
         'signalQuality must be between 0.0 and 1.0',
       ),
       assert(
         batteryPercent == null ||
             (batteryPercent >= 0 && batteryPercent <= 100),
         'batteryPercent must be between 0 and 100 when provided',
       );

  final String deviceId;
  final int heartRateBpm;
  final DateTime timestamp;
  final double signalQuality;
  final double? hrvMs;
  final double? gsrMicrosiemens;
  final double? skinTempCelsius;
  final int? batteryPercent;
  final bool panicPatternDetected;
  final double? panicConfidence;
  final bool manualSosPressed;

  /// Parses a JSON telemetry payload from the ESP32 firmware.
  ///
  /// Falls back to [DateTime.now] if `timestamp` is omitted (e.g., MCU without RTC).
  factory HardwareTelemetryPacket.fromJson(Map<String, dynamic> json) {
    final rawHr = json['heartRateBpm'];
    if (rawHr is! num || rawHr < 0) {
      throw const FormatException('Invalid or missing heartRateBpm');
    }

    final rawTimestamp = json['timestamp'];
    final timestamp = rawTimestamp is String
        ? (DateTime.tryParse(rawTimestamp) ?? DateTime.now())
        : DateTime.now();

    final rawQuality = json['signalQuality'];
    final signalQuality = rawQuality is num
        ? rawQuality.toDouble().clamp(0.0, 1.0)
        : 1.0;

    final rawBattery = json['batteryPercent'];
    final batteryPercent = rawBattery is num
        ? rawBattery.toInt().clamp(0, 100)
        : null;

    final rawConfidence = json['panicConfidence'];
    final panicConfidence = rawConfidence is num
        ? rawConfidence.toDouble().clamp(0.0, 1.0)
        : null;

    return HardwareTelemetryPacket(
      deviceId: (json['deviceId'] as String?)?.trim().isNotEmpty == true
          ? (json['deviceId'] as String).trim()
          : 'ESP32-UNKNOWN',
      heartRateBpm: rawHr.round(),
      timestamp: timestamp,
      signalQuality: signalQuality,
      hrvMs: (json['hrvMs'] as num?)?.toDouble(),
      gsrMicrosiemens: (json['gsrMicrosiemens'] as num?)?.toDouble(),
      skinTempCelsius: (json['skinTempCelsius'] as num?)?.toDouble(),
      batteryPercent: batteryPercent,
      panicPatternDetected: json['panicPatternDetected'] == true,
      panicConfidence: panicConfidence,
      manualSosPressed: json['manualSosPressed'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'heartRateBpm': heartRateBpm,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'signalQuality': signalQuality,
      if (hrvMs != null) 'hrvMs': hrvMs,
      if (gsrMicrosiemens != null) 'gsrMicrosiemens': gsrMicrosiemens,
      if (skinTempCelsius != null) 'skinTempCelsius': skinTempCelsius,
      if (batteryPercent != null) 'batteryPercent': batteryPercent,
      'panicPatternDetected': panicPatternDetected,
      if (panicConfidence != null) 'panicConfidence': panicConfidence,
      'manualSosPressed': manualSosPressed,
    };
  }

  /// Maps this hardware packet to a non-diagnostic [BiometricReading].
  BiometricReading toBiometricReading({String sourceLabel = 'ESP32 Wearable'}) {
    final level = switch (heartRateBpm) {
      < 90 => PhysiologicalStressLevel.low,
      < 110 => PhysiologicalStressLevel.moderate,
      < 130 => PhysiologicalStressLevel.elevated,
      _ => PhysiologicalStressLevel.high,
    };

    final score = ((heartRateBpm - 55) / (155 - 55) * 100.0).clamp(0.0, 100.0);

    return BiometricReading(
      timestamp: timestamp,
      heartRateBpm: heartRateBpm,
      hrvMs: hrvMs,
      gsrMicrosiemens: gsrMicrosiemens,
      skinTempCelsius: skinTempCelsius,
      stressScore: score,
      stressLevel: level,
      signalQuality: signalQuality,
      isSimulated: false,
      sourceLabel: sourceLabel,
    );
  }

  /// Maps this packet to a [PanicDetectionEvent] if [panicPatternDetected] is true.
  PanicDetectionEvent? toPanicDetectionEvent() {
    if (!panicPatternDetected) return null;
    return PanicDetectionEvent(
      id: 'hw-det-${timestamp.microsecondsSinceEpoch}',
      detectedAt: timestamp,
      triggerSummary: 'ESP32 wearable panic-pattern event ($deviceId)',
      heartRateSnapshotBpm: heartRateBpm,
      confidenceScore: panicConfidence,
      readingSnapshot: toBiometricReading(),
      isSimulated: false,
      wasAutoAlertTriggered: true,
    );
  }
}
