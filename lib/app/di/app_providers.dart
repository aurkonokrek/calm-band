import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/detection_config.dart';
import '../../data/datasources/mock/mock_wearable_simulator.dart';
import '../../data/repositories/alert_repository_impl.dart';
import '../../data/repositories/emergency_contact_repository_impl.dart';
import '../../data/repositories/wearable_telemetry_repository_impl.dart';
import '../../domain/repositories/wearable_telemetry_repository.dart';
import '../../data/services/mock_alert_notification_gateway.dart';
import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/panic_detection_event.dart';
import '../../domain/entities/simulated_notification_record.dart';
import '../../domain/entities/stress_alert.dart';
import '../../domain/entities/wearable_status.dart';

/// Controls the active Material theme mode across the prototype session.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// Default "Active Only" filter preference for the Emergency Contact inbox.
final contactDefaultActiveOnlyProvider = StateProvider<bool>((ref) => false);

/// Provides configurable hardware, detection, and delivery settings.
final detectionConfigProvider = Provider<DetectionConfig>(
  (ref) => const DetectionConfig(),
);

/// Controls whether periodic background simulation ticks run.
///
/// Defaults to `true` in the app; can be overridden to `false` in tests if
/// needed while keeping explicit simulation triggers functional.
final enablePeriodicSimulationProvider = Provider<bool>((ref) => true);

/// Shared telemetry repository for the prototype session.
///
/// Typed as [WearableTelemetryRepository] so future ESP32 hardware adapters
/// can replace [WearableTelemetryRepositoryImpl] without changing consumers.
final wearableRepositoryProvider = Provider<WearableTelemetryRepository>((
  ref,
) {
  final config = ref.watch(detectionConfigProvider);
  final periodic = ref.watch(enablePeriodicSimulationProvider);
  final simulator = MockWearableSimulator(
    config: config,
    startPeriodicStream: periodic,
  );
  final repository = WearableTelemetryRepositoryImpl(simulator: simulator);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Reactive wearable telemetry + detection snapshot shared across roles.
class WearableSessionState {
  const WearableSessionState({
    required this.status,
    required this.latestReading,
    required this.recentReadings,
    this.latestDetectionEvent,
  });

  final WearableStatus status;
  final BiometricReading latestReading;
  final List<BiometricReading> recentReadings;
  final PanicDetectionEvent? latestDetectionEvent;

  WearableSessionState copyWith({
    WearableStatus? status,
    BiometricReading? latestReading,
    List<BiometricReading>? recentReadings,
    PanicDetectionEvent? latestDetectionEvent,
  }) {
    return WearableSessionState(
      status: status ?? this.status,
      latestReading: latestReading ?? this.latestReading,
      recentReadings: recentReadings ?? this.recentReadings,
      latestDetectionEvent: latestDetectionEvent ?? this.latestDetectionEvent,
    );
  }
}

class WearableStateNotifier extends StateNotifier<WearableSessionState> {
  WearableStateNotifier({
    required WearableTelemetryRepository repository,
    required this._onPanicDetected,
  }) : _repository = repository,
       super(
         WearableSessionState(
           status: repository.currentStatus,
           latestReading: repository.latestReading,
           recentReadings: repository.buildInitialHistory(count: 14),
         ),
       ) {
    _statusSub = _repository.watchStatus().listen((status) {
      state = state.copyWith(status: status);
    });
    _readingSub = _repository.watchReadings().listen((reading) {
      final updatedHistory = [...state.recentReadings, reading];
      if (updatedHistory.length > 24) {
        updatedHistory.removeAt(0);
      }
      state = state.copyWith(
        latestReading: reading,
        recentReadings: List.unmodifiable(updatedHistory),
      );
    });
    _detectionSub = _repository.watchDetectionEvents().listen((event) {
      state = state.copyWith(latestDetectionEvent: event);
      _onPanicDetected(event);
    });
  }

  final WearableTelemetryRepository _repository;
  final void Function(PanicDetectionEvent event) _onPanicDetected;
  StreamSubscription<WearableStatus>? _statusSub;
  StreamSubscription<BiometricReading>? _readingSub;
  StreamSubscription<PanicDetectionEvent>? _detectionSub;

  void setScenario(WearableSimulationScenario scenario) {
    _repository.setScenario(scenario);
  }

  void toggleConnection() {
    _repository.toggleConnection();
  }

  void pairSimulatedDevice({
    required String deviceName,
    required String deviceId,
  }) {
    _repository.pairSimulatedDevice(
      deviceName: deviceName,
      deviceId: deviceId,
    );
  }

  void disconnectDevice() {
    _repository.disconnectDevice();
  }

  void reconnectDevice() {
    _repository.reconnectDevice();
  }

  PanicDetectionEvent triggerSimulatedPanicDetection() {
    return _repository.triggerSimulatedPanicDetection();
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _readingSub?.cancel();
    _detectionSub?.cancel();
    super.dispose();
  }
}

/// Manages registered emergency contacts and notification preferences.
class EmergencyContactsNotifier extends StateNotifier<List<EmergencyContact>> {
  EmergencyContactsNotifier(this._repository) : super(_repository.getContacts());

  final EmergencyContactRepositoryImpl _repository;

  void addContact(EmergencyContact contact) {
    state = _repository.addContact(contact);
  }

  void updateContact(EmergencyContact contact) {
    state = _repository.updateContact(contact);
  }

  void removeContact(String contactId) {
    state = _repository.removeContact(contactId);
  }

  void setPrimaryContact(String contactId) {
    state = _repository.setPrimaryContact(contactId);
  }

  void toggleAutomaticPanicPreference(String contactId, bool enabled) {
    final target = state.where((c) => c.id == contactId).firstOrNull;
    if (target == null) return;
    updateContact(target.copyWith(canReceiveAutomaticPanicAlerts: enabled));
  }

  void toggleManualSosPreference(String contactId, bool enabled) {
    final target = state.where((c) => c.id == contactId).firstOrNull;
    if (target == null) return;
    updateContact(target.copyWith(canReceiveManualSos: enabled));
  }
}

final emergencyContactsProvider =
    StateNotifierProvider<EmergencyContactsNotifier, List<EmergencyContact>>((
      ref,
    ) {
      return EmergencyContactsNotifier(EmergencyContactRepositoryImpl());
    });

/// Shared alert feed and simulated in-app notification logs across both roles.
class AlertFeedState {
  const AlertFeedState({
    this.alerts = const [],
    this.notifications = const [],
  });

  final List<StressAlert> alerts;
  final List<SimulatedNotificationRecord> notifications;

  List<StressAlert> get activeAlerts =>
      alerts.where((a) => a.isActiveForContacts).toList();

  List<StressAlert> get unacknowledgedAlerts =>
      alerts.where((a) => a.status == AlertStatus.dispatched).toList();
}

class AlertsNotifier extends StateNotifier<AlertFeedState> {
  AlertsNotifier({
    required this._repository,
    required this._ref,
  }) : super(const AlertFeedState());

  final AlertRepositoryImpl _repository;
  final Ref _ref;

  /// Automatically creates and dispatches a simulated alert when a panic
  /// detection event arrives—without requiring wearer confirmation.
  StressAlert handleAutomaticPanicDetection(PanicDetectionEvent event) {
    final contacts = _ref.read(emergencyContactsProvider);
    final alert = _repository.createAutomaticPanicAlert(
      detectionEvent: event,
      contacts: contacts,
    );
    _syncState();
    return alert;
  }

  /// Creates an explicit manual SOS alert separate from automatic detection.
  StressAlert triggerManualSos({
    BiometricReading? latestReading,
    String? note,
  }) {
    final contacts = _ref.read(emergencyContactsProvider);
    final alert = _repository.createManualSosAlert(
      contacts: contacts,
      latestReading: latestReading,
      note: note,
    );
    _syncState();
    return alert;
  }

  void acknowledgeAlert({
    required String alertId,
    required String contactId,
  }) {
    _repository.acknowledgeAlert(alertId: alertId, contactId: contactId);
    _syncState();
  }

  void resolveAlert(String alertId) {
    _repository.resolveAlert(alertId: alertId);
    _syncState();
  }

  void _syncState() {
    state = AlertFeedState(
      alerts: _repository.currentAlerts,
      notifications: _repository.currentNotificationRecords,
    );
  }
}

final alertsProvider = StateNotifierProvider<AlertsNotifier, AlertFeedState>((
  ref,
) {
  final repository = AlertRepositoryImpl(
    notificationGateway: MockAlertNotificationGateway(),
  );
  return AlertsNotifier(repository: repository, ref: ref);
});

final wearableStateProvider =
    StateNotifierProvider<WearableStateNotifier, WearableSessionState>((ref) {
      final repository = ref.watch(wearableRepositoryProvider);
      return WearableStateNotifier(
        repository: repository,
        onPanicDetected: (event) {
          ref.read(alertsProvider.notifier).handleAutomaticPanicDetection(event);
        },
      );
    });
