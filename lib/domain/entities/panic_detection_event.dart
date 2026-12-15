import 'biometric_reading.dart';

/// Immutable domain model representing a possible panic-episode detection event.
///
/// Kept distinct from both raw [BiometricReading] samples (so elevated heart
/// rate alone is never treated as a panic attack) and dispatched [StressAlert]
/// records (so detection logic stays decoupled from alert delivery).
class PanicDetectionEvent {
  const PanicDetectionEvent({
    required this.id,
    required this.detectedAt,
    required this.triggerSummary,
    required this.heartRateSnapshotBpm,
    this.confidenceScore,
    this.readingSnapshot,
    this.isSimulated = false,
    this.wasAutoAlertTriggered = false,
  }) : assert(
         heartRateSnapshotBpm >= 0,
         'heartRateSnapshotBpm cannot be negative',
       ),
       assert(
         confidenceScore == null ||
             (confidenceScore >= 0.0 && confidenceScore <= 1.0),
         'confidenceScore must be between 0.0 and 1.0 when provided',
       );

  /// Unique detection event identifier.
  final String id;

  /// Timestamp when the possible panic pattern was detected.
  final DateTime detectedAt;

  /// Human-readable description of the detection source (e.g., simulated event).
  final String triggerSummary;

  /// Heart rate (BPM) captured at the moment of detection.
  final int heartRateSnapshotBpm;

  /// Optional model confidence in [0.0, 1.0]; omitted when unconfirmed or
  /// non-calibrated so invented percentages are never required.
  final double? confidenceScore;

  /// Optional full biometric snapshot captured at detection time.
  final BiometricReading? readingSnapshot;

  /// Whether this event originated from Phase 2 hardware simulation.
  final bool isSimulated;

  /// Whether this detection event initiated an automatic alert.
  final bool wasAutoAlertTriggered;

  PanicDetectionEvent copyWith({
    String? id,
    DateTime? detectedAt,
    String? triggerSummary,
    int? heartRateSnapshotBpm,
    double? confidenceScore,
    BiometricReading? readingSnapshot,
    bool? isSimulated,
    bool? wasAutoAlertTriggered,
  }) {
    return PanicDetectionEvent(
      id: id ?? this.id,
      detectedAt: detectedAt ?? this.detectedAt,
      triggerSummary: triggerSummary ?? this.triggerSummary,
      heartRateSnapshotBpm: heartRateSnapshotBpm ?? this.heartRateSnapshotBpm,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      readingSnapshot: readingSnapshot ?? this.readingSnapshot,
      isSimulated: isSimulated ?? this.isSimulated,
      wasAutoAlertTriggered:
          wasAutoAlertTriggered ?? this.wasAutoAlertTriggered,
    );
  }
}
