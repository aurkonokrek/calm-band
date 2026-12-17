import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Top-level background message handler for FCM.
///
/// Runs in a separate isolate on Android when the app is in the background or
/// terminated. Never performs UI navigation and safely tolerates incomplete
/// message payloads.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
  // Background payload is available via message.messageId / message.data.
  // No UI navigation or token logging is performed here.
}

/// Foundational Firebase Cloud Messaging service.
///
/// Guards all [FirebaseMessaging] calls to supported mobile platforms
/// (currently Android) so Windows desktop and other unsupported platforms
/// remain safe.
class FcmPushService {
  FcmPushService([this._messaging]);

  final FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _localInitialized = false;

  static const AndroidNotificationChannel emergencyChannel =
      AndroidNotificationChannel(
        'calm_band_emergency_alerts',
        'Emergency Alerts',
        description: 'High-priority notifications for Manual SOS and Panic Detection alerts.',
        importance: Importance.max,
        playSound: true,
      );

  /// Initializes the Android notification channel and tap callback for
  /// foreground system-tray notifications. Safe no-op on non-Android/tests.
  Future<void> initializeForegroundNotifications({
    void Function(String? alertId)? onTapAlert,
  }) async {
    if (!isSupported || (_messaging == null && Firebase.apps.isEmpty)) return;
    if (_localInitialized) return;
    _localInitialized = true;

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        onTapAlert?.call(response.payload);
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(emergencyChannel);
  }

  /// Displays an Android system-tray notification for a foreground FCM message.
  Future<void> showForegroundNotification(RemoteMessage message) async {
    if (!isSupported || !_localInitialized) return;
    final title = message.notification?.title ?? 'Calm Band Emergency Alert';
    final body =
        message.notification?.body ?? 'An emergency alert requires attention.';
    final alertId = message.data['alert_id'] as String?;

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          emergencyChannel.id,
          emergencyChannel.name,
          channelDescription: emergencyChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
          playSound: true,
        ),
      ),
      payload: alertId,
    );
  }

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  FirebaseMessaging? get _instance {
    if (!isSupported) return null;
    if (_messaging != null) return _messaging;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseMessaging.instance;
  }

  /// Explicitly requests notification permission from the user.
  /// Must not be called automatically during application startup.
  Future<NotificationSettings?> requestPermission() async {
    final messaging = _instance;
    if (messaging == null) return null;
    return messaging.requestPermission(alert: true, badge: true, sound: true);
  }

  /// Checks current notification authorization status without prompting.
  Future<AuthorizationStatus?> getAuthorizationStatus() async {
    final messaging = _instance;
    if (messaging == null) return null;
    final settings = await messaging.getNotificationSettings();
    return settings.authorizationStatus;
  }

  /// Retrieves the current FCM device token, or `null` on unsupported platforms.
  Future<String?> getToken() async {
    final messaging = _instance;
    if (messaging == null) return null;
    return messaging.getToken();
  }

  /// Emits whenever the FCM device token is rotated.
  Stream<String> get onTokenRefresh {
    final messaging = _instance;
    if (messaging == null) return const Stream<String>.empty();
    return messaging.onTokenRefresh;
  }

  /// Emits foreground FCM messages while the app is open.
  Stream<RemoteMessage> get onMessage {
    if (!isSupported || (_messaging == null && Firebase.apps.isEmpty)) {
      return const Stream<RemoteMessage>.empty();
    }
    return FirebaseMessaging.onMessage;
  }

  /// Emits when the user taps a notification while the app is in background.
  Stream<RemoteMessage> get onMessageOpenedApp {
    if (!isSupported || (_messaging == null && Firebase.apps.isEmpty)) {
      return const Stream<RemoteMessage>.empty();
    }
    return FirebaseMessaging.onMessageOpenedApp;
  }

  /// Returns the [RemoteMessage] that launched the app from a terminated state.
  Future<RemoteMessage?> getInitialMessage() async {
    final messaging = _instance;
    if (messaging == null) return null;
    return messaging.getInitialMessage();
  }
}
