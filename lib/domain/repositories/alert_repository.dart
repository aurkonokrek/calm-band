import '../entities/biometric_reading.dart';
import '../entities/emergency_contact.dart';
import '../entities/panic_detection_event.dart';
import '../entities/simulated_notification_record.dart';
import '../entities/stress_alert.dart';

/// Contract for creating, acknowledging, and resolving simulated alerts.
abstract interface class AlertRepository {
  List<StressAlert> get currentAlerts;

  List<SimulatedNotificationRecord> get currentNotificationRecords;

  StressAlert createAutomaticPanicAlert({
    required PanicDetectionEvent detectionEvent,
    required List<EmergencyContact> contacts,
  });

  StressAlert createManualSosAlert({
    required List<EmergencyContact> contacts,
    BiometricReading? latestReading,
    String? note,
  });

  StressAlert? acknowledgeAlert({
    required String alertId,
    required String contactId,
  });

  StressAlert? resolveAlert({
    required String alertId,
  });
}
