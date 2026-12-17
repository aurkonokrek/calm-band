import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'di/app_providers.dart';
import 'router/app_router.dart';
import 'router/route_names.dart';
import 'theme/app_theme.dart';

/// Root widget configuring the Material 3 themes, theme mode, and routing.
class CalmBandApp extends ConsumerStatefulWidget {
  const CalmBandApp({super.key});

  @override
  ConsumerState<CalmBandApp> createState() => _CalmBandAppState();
}

class _CalmBandAppState extends ConsumerState<CalmBandApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  final Set<String> _handledForegroundIds = <String>{};

  @override
  void initState() {
    super.initState();
    final fcm = ref.read(fcmPushServiceProvider);
    if (fcm.isSupported) {
      unawaited(
        fcm.initializeForegroundNotifications(
          onTapAlert: (alertId) {
            if (alertId != null && alertId.isNotEmpty) {
              _navigatorKey.currentState?.pushNamed(
                RouteNames.alertDetail,
                arguments: alertId,
              );
            }
          },
        ),
      );
      _openedAppSub = fcm.onMessageOpenedApp.listen(_handleNotificationTap);
      _foregroundSub = fcm.onMessage.listen(_handleForegroundMessage);
      unawaited(
        fcm.getInitialMessage().then((msg) {
          if (msg != null) _handleNotificationTap(msg);
        }),
      );
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final msgId = message.messageId;
    if (msgId != null && !_handledForegroundIds.add(msgId)) return;

    final fcm = ref.read(fcmPushServiceProvider);
    unawaited(fcm.showForegroundNotification(message));

    final title = message.notification?.title ?? 'Calm Band Emergency Alert';
    final body =
        message.notification?.body ?? 'An emergency alert requires attention.';
    final alertId = message.data['alert_id'];

    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('$title — $body'),
        duration: const Duration(seconds: 6),
        action: (alertId is String && alertId.isNotEmpty)
            ? SnackBarAction(
                label: 'Open',
                onPressed: () => _navigatorKey.currentState?.pushNamed(
                  RouteNames.alertDetail,
                  arguments: alertId,
                ),
              )
            : null,
      ),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    final alertId = message.data['alert_id'];
    if (alertId is String && alertId.isNotEmpty) {
      _navigatorKey.currentState?.pushNamed(
        RouteNames.alertDetail,
        arguments: alertId,
      );
    }
  }

  @override
  void dispose() {
    _openedAppSub?.cancel();
    _foregroundSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(fcmTokenRefreshSyncProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      title: 'Calm Band',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      initialRoute: RouteNames.onboarding,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
