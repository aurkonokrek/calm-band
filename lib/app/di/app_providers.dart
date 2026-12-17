import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../core/constants/detection_config.dart';
import '../../data/datasources/mock/mock_wearable_simulator.dart';
import '../../data/repositories/alert_repository_impl.dart';
import '../../data/repositories/emergency_contact_repository_impl.dart';
import '../../data/repositories/supabase_alert_repository.dart';
import '../../data/repositories/supabase_auth_repository.dart';
import '../../data/repositories/supabase_connections_repository.dart';
import '../../data/repositories/supabase_contact_invitation_repository.dart';
import '../../data/repositories/supabase_emergency_contact_repository.dart';
import '../../data/repositories/supabase_messaging_repository.dart';
import '../../data/repositories/supabase_notification_center_repository.dart';
import '../../data/repositories/supabase_push_token_repository.dart';
import '../../data/repositories/wearable_telemetry_repository_impl.dart';
import '../../domain/repositories/wearable_telemetry_repository.dart';
import '../../data/services/fcm_push_service.dart';
import '../../data/services/mock_alert_notification_gateway.dart';
import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/emergency_contact.dart';
import '../../domain/entities/panic_detection_event.dart';
import '../../domain/entities/simulated_notification_record.dart';
import '../../domain/entities/stress_alert.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/entities/wearable_status.dart';

/// Foundational FCM push service (Android-guarded; no-op on Windows/web).
final fcmPushServiceProvider = Provider<FcmPushService>((ref) {
  return FcmPushService();
});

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
final wearableRepositoryProvider = Provider<WearableTelemetryRepository>((ref) {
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
    _repository.pairSimulatedDevice(deviceName: deviceName, deviceId: deviceId);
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

/// True when configured Supabase initialization failed before runApp.
final supabaseInitializationFailedProvider = Provider<bool>((ref) => false);

/// The single initialized Supabase client shared by all backend repositories.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

/// Provides [SupabaseAuthRepository] when the shared client is initialized.
final supabaseAuthRepositoryProvider = Provider<SupabaseAuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAuthRepository(client);
});

/// Reactive Supabase Auth session stream; yields `null` in mock/demo mode.
final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final authRepo = ref.watch(supabaseAuthRepositoryProvider);
  if (authRepo == null) {
    yield null;
    return;
  }
  yield authRepo.currentSession;
  yield* authRepo.authStateChanges.map((event) => event.session);
});

/// Returns the authenticated Supabase user ID when Supabase is configured
/// and a user is signed in; otherwise `null` (mock/demo mode).
final authenticatedUserIdProvider = Provider<String?>((ref) {
  final authRepo = ref.watch(supabaseAuthRepositoryProvider);
  if (authRepo == null) return null;
  final sessionAsync = ref.watch(authSessionProvider);
  return sessionAsync.valueOrNull?.user.id ?? authRepo.currentUser?.id;
});

/// Loads the signed-in user's `public.profiles` record, or `null` in mock mode.
final userProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final authRepo = ref.watch(supabaseAuthRepositoryProvider);
  final userId = ref.watch(authenticatedUserIdProvider);
  if (authRepo == null || userId == null) return null;
  return authRepo.fetchProfile(userId);
});

/// Provides [SupabaseEmergencyContactRepository] only when Supabase is
/// configured and a user is authenticated.
final supabaseEmergencyContactRepositoryProvider =
    Provider<SupabaseEmergencyContactRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null ? null : SupabaseEmergencyContactRepository(client);
    });

/// Provides [SupabaseAlertRepository] only when Supabase is configured
/// and a user is authenticated.
final supabaseAlertRepositoryProvider = Provider<SupabaseAlertRepository?>((
  ref,
) {
  final userId = ref.watch(authenticatedUserIdProvider);
  if (userId == null) return null;
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAlertRepository(client);
});

/// Provides [SupabasePushTokenRepository] when authenticated.
final supabasePushTokenRepositoryProvider =
    Provider<SupabasePushTokenRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null ? null : SupabasePushTokenRepository(client);
    });

/// Provides [SupabaseContactInvitationRepository] when authenticated.
final supabaseContactInvitationRepositoryProvider =
    Provider<SupabaseContactInvitationRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null
          ? null
          : SupabaseContactInvitationRepository(client);
    });

/// Provides [SupabaseConnectionsRepository] when authenticated.
final supabaseConnectionsRepositoryProvider =
    Provider<SupabaseConnectionsRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null ? null : SupabaseConnectionsRepository(client);
    });

/// Provides [SupabaseNotificationCenterRepository] when authenticated.
final supabaseNotificationCenterRepositoryProvider =
    Provider<SupabaseNotificationCenterRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null
          ? null
          : SupabaseNotificationCenterRepository(client);
    });

/// Provides [SupabaseMessagingRepository] when authenticated.
final supabaseMessagingRepositoryProvider =
    Provider<SupabaseMessagingRepository?>((ref) {
      final userId = ref.watch(authenticatedUserIdProvider);
      if (userId == null) return null;
      final client = ref.watch(supabaseClientProvider);
      return client == null ? null : SupabaseMessagingRepository(client);
    });

/// Streams persistent Notification Center items for the signed-in user.
final notificationsStreamProvider = StreamProvider<List<AppNotificationItem>>((
  ref,
) {
  final repo = ref.watch(supabaseNotificationCenterRepositoryProvider);
  final userId = ref.watch(authenticatedUserIdProvider);
  if (repo == null || userId == null) {
    return Stream.value(const <AppNotificationItem>[]);
  }
  return repo.watchNotifications(userId);
});

/// Count of unread notifications in the Notification Center.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsStreamProvider).valueOrNull ?? const [];
  return items.where((n) => !n.isRead).length;
});

/// Automatically syncs rotated FCM tokens to Supabase when authenticated on
/// Android. Does not request notification permission at startup.
final fcmTokenRefreshSyncProvider = Provider<void>((ref) {
  final fcm = ref.watch(fcmPushServiceProvider);
  final tokenRepo = ref.watch(supabasePushTokenRepositoryProvider);
  final userId = ref.watch(authenticatedUserIdProvider);
  if (!fcm.isSupported || tokenRepo == null || userId == null) return;

  final sub = fcm.onTokenRefresh.listen((token) {
    if (token.isNotEmpty) {
      unawaited(
        tokenRepo
            .upsertToken(userId: userId, token: token, platform: 'android')
            .catchError((_) {}),
      );
    }
  });
  ref.onDispose(sub.cancel);
});

/// Manages registered emergency contacts and notification preferences.
class EmergencyContactsNotifier extends StateNotifier<List<EmergencyContact>> {
  EmergencyContactsNotifier(
    this._repository, {
    this._supabaseRepository,
    this._authenticatedUserId,
  }) : super(_repository.getContacts()) {
    if (_supabaseRepository != null && _authenticatedUserId != null) {
      _loadFromSupabase();
    }
  }

  final EmergencyContactRepositoryImpl _repository;
  final SupabaseEmergencyContactRepository? _supabaseRepository;
  final String? _authenticatedUserId;

  Future<void> _loadFromSupabase() async {
    final remote = _supabaseRepository;
    final userId = _authenticatedUserId;
    if (remote == null || userId == null) return;
    try {
      final contacts = await remote.fetchContacts(userId);
      if (mounted && contacts.isNotEmpty) {
        state = contacts;
      }
    } catch (_) {
      // Keep local/mock state if remote fetch fails.
    }
  }

  void addContact(EmergencyContact contact) {
    state = _repository.addContact(contact);
    _syncUpsert(contact);
  }

  void updateContact(EmergencyContact contact) {
    state = _repository.updateContact(contact);
    _syncUpsert(contact);
  }

  void removeContact(String contactId) {
    state = _repository.removeContact(contactId);
    final remote = _supabaseRepository;
    if (remote != null && _authenticatedUserId != null) {
      unawaited(remote.deleteContact(contactId).catchError((_) {}));
    }
  }

  void setPrimaryContact(String contactId) {
    state = _repository.setPrimaryContact(contactId);
    for (final contact in state) {
      _syncUpsert(contact);
    }
  }

  void _syncUpsert(EmergencyContact contact) {
    final remote = _supabaseRepository;
    final userId = _authenticatedUserId;
    if (remote == null || userId == null) return;
    unawaited(
      remote
          .upsertContact(wearerId: userId, contact: contact)
          .catchError((_) {}),
    );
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
      return EmergencyContactsNotifier(
        EmergencyContactRepositoryImpl(),
        supabaseRepository: ref.watch(
          supabaseEmergencyContactRepositoryProvider,
        ),
        authenticatedUserId: ref.watch(authenticatedUserIdProvider),
      );
    });

/// Shared alert feed and simulated in-app notification logs across both roles.
class AlertFeedState {
  const AlertFeedState({
    this.alerts = const [],
    this.notifications = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<StressAlert> alerts;
  final List<SimulatedNotificationRecord> notifications;
  final bool isLoading;
  final String? errorMessage;

  List<StressAlert> get activeAlerts =>
      alerts.where((a) => a.isActiveForContacts).toList();

  List<StressAlert> get unacknowledgedAlerts =>
      alerts.where((a) => a.status == AlertStatus.dispatched).toList();
}

class AlertsNotifier extends StateNotifier<AlertFeedState> {
  AlertsNotifier({
    required this._repository,
    required this._ref,
    this._supabaseRepository,
    this._authenticatedUserId,
  }) : super(const AlertFeedState()) {
    if (_supabaseRepository != null && _authenticatedUserId != null) {
      _subscribeRealtime();
    }
  }

  final AlertRepositoryImpl _repository;
  final Ref _ref;
  final SupabaseAlertRepository? _supabaseRepository;
  final String? _authenticatedUserId;
  StreamSubscription<List<StressAlert>>? _realtimeSub;

  void _subscribeRealtime() {
    final remote = _supabaseRepository;
    if (remote == null || _realtimeSub != null) return;

    state = AlertFeedState(
      alerts: state.alerts,
      notifications: state.notifications,
      isLoading: true,
    );

    _realtimeSub = remote.watchAlerts().listen(
      (remoteAlerts) {
        final seen = <String>{};
        final deduped = <StressAlert>[];
        for (final alert in remoteAlerts) {
          if (seen.add(alert.id)) {
            deduped.add(alert);
          }
        }
        state = AlertFeedState(
          alerts: deduped,
          notifications: state.notifications,
          isLoading: false,
        );
      },
      onError: (Object error) {
        state = AlertFeedState(
          alerts: state.alerts,
          notifications: state.notifications,
          isLoading: false,
          errorMessage: error.toString(),
        );
      },
    );
  }

  /// Automatically creates and dispatches a simulated alert when a panic
  /// detection event arrives—without requiring wearer confirmation.
  StressAlert handleAutomaticPanicDetection(PanicDetectionEvent event) {
    final contacts = _ref.read(emergencyContactsProvider);
    final alert = _repository.createAutomaticPanicAlert(
      detectionEvent: event,
      contacts: contacts,
    );
    _syncState();
    _persistAlertToSupabase(alert);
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
    _persistAlertToSupabase(alert);
    return alert;
  }

  void _persistAlertToSupabase(StressAlert alert) {
    final remote = _supabaseRepository;
    final userId = _authenticatedUserId;
    if (remote == null || userId == null) return;
    unawaited(
      remote
          .createAlert(
            wearerId: userId,
            alert: alert,
            recipientContactIds: alert.notifiedContactIds,
          )
          .then((_) async {
            final client = _ref.read(supabaseClientProvider);
            if (client == null) return;
            await client.functions
                .invoke(
                  'send-alert-push',
                  body: <String, dynamic>{'alert_id': alert.id},
                )
                .catchError((_) => const FunctionResponse(status: 200));
          })
          .catchError((Object error) {
            if (mounted) {
              state = AlertFeedState(
                alerts: state.alerts,
                notifications: state.notifications,
                errorMessage: error.toString(),
              );
            }
          }),
    );
  }

  void acknowledgeAlert({required String alertId, required String contactId}) {
    _repository.acknowledgeAlert(alertId: alertId, contactId: contactId);
    _syncState();
    final remote = _supabaseRepository;
    if (remote != null && _authenticatedUserId != null) {
      unawaited(remote.acknowledgeAlert(alertId).catchError((_) {}));
    }
  }

  void resolveAlert(String alertId) {
    _repository.resolveAlert(alertId: alertId);
    _syncState();
    final remote = _supabaseRepository;
    if (remote != null && _authenticatedUserId != null) {
      unawaited(remote.resolveAlert(alertId).catchError((_) {}));
    }
  }

  void _syncState() {
    state = AlertFeedState(
      alerts: _repository.currentAlerts,
      notifications: _repository.currentNotificationRecords,
    );
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }
}

final alertsProvider = StateNotifierProvider<AlertsNotifier, AlertFeedState>((
  ref,
) {
  final repository = AlertRepositoryImpl(
    notificationGateway: MockAlertNotificationGateway(),
  );
  return AlertsNotifier(
    repository: repository,
    ref: ref,
    supabaseRepository: ref.watch(supabaseAlertRepositoryProvider),
    authenticatedUserId: ref.watch(authenticatedUserIdProvider),
  );
});

final wearableStateProvider =
    StateNotifierProvider<WearableStateNotifier, WearableSessionState>((ref) {
      final repository = ref.watch(wearableRepositoryProvider);
      return WearableStateNotifier(
        repository: repository,
        onPanicDetected: (event) {
          ref
              .read(alertsProvider.notifier)
              .handleAutomaticPanicDetection(event);
        },
      );
    });
