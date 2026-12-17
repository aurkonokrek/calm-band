import 'package:flutter_test/flutter_test.dart';
import 'package:calm_band/domain/entities/biometric_reading.dart';
import 'package:calm_band/domain/entities/hardware_telemetry_packet.dart';

void main() {
  test(
    'HardwareTelemetryPacket parses JSON and maps non-simulated reading',
    () {
      final packet = HardwareTelemetryPacket.fromJson({
        'deviceId': 'ESP32-PM-01',
        'heartRateBpm': 124,
        'timestamp': '2026-12-15T10:30:00Z',
        'signalQuality': 0.92,
        'batteryPercent': 84,
        'panicPatternDetected': false,
      });

      expect(packet.deviceId, 'ESP32-PM-01');
      expect(packet.heartRateBpm, 124);
      expect(packet.batteryPercent, 84);

      final reading = packet.toBiometricReading();
      expect(reading.isSimulated, isFalse);
      expect(reading.heartRateBpm, 124);
      expect(reading.stressLevel, PhysiologicalStressLevel.elevated);
      expect(reading.hrvMs, isNull);

      // High HR alone must not produce a panic detection event.
      expect(packet.toPanicDetectionEvent(), isNull);
    },
  );

  test(
    'HardwareTelemetryPacket emits PanicDetectionEvent only when flagged',
    () {
      final packet = HardwareTelemetryPacket.fromJson({
        'deviceId': 'ESP32-PM-01',
        'heartRateBpm': 138,
        'panicPatternDetected': true,
        'panicConfidence': 0.81,
      });

      final event = packet.toPanicDetectionEvent();
      expect(event, isNotNull);
      expect(event!.isSimulated, isFalse);
      expect(event.heartRateSnapshotBpm, 138);
      expect(event.confidenceScore, 0.81);
    },
  );

  test('HardwareTelemetryPacket rejects negative or missing heartRateBpm', () {
    expect(
      () => HardwareTelemetryPacket.fromJson({'heartRateBpm': -5}),
      throwsFormatException,
    );
    expect(
      () => HardwareTelemetryPacket.fromJson({'deviceId': 'ESP32'}),
      throwsFormatException,
    );
  });
}
