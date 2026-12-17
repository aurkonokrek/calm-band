import 'package:material_ui/material_ui.dart';

import '../../features/auth_onboarding/presentation/screens/auth_screen.dart';
import '../../features/auth_onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/auth_onboarding/presentation/screens/role_selection_screen.dart';
import '../../features/connections/presentation/screens/connections_screen.dart';
import '../../features/emergency_contact_dashboard/presentation/screens/alert_detail_screen.dart';
import '../../features/emergency_contact_dashboard/presentation/screens/contact_settings_screen.dart';
import '../../features/emergency_contact_dashboard/presentation/screens/emergency_contact_home_screen.dart';
import '../../features/messaging/presentation/screens/chat_screen.dart';
import '../../features/messaging/presentation/screens/conversations_screen.dart';
import '../../features/notifications/presentation/screens/notification_center_screen.dart';
import '../../features/wearer_dashboard/presentation/screens/device_management_screen.dart';
import '../../features/wearer_dashboard/presentation/screens/device_pairing_screen.dart';
import '../../features/wearer_dashboard/presentation/screens/wearer_home_screen.dart';
import '../../features/wearer_dashboard/presentation/screens/wearer_settings_screen.dart';
import 'route_names.dart';

/// Centralized route generator separating onboarding, role selection, Wearer,
/// Emergency Contact, Settings, and Device Management prototype workspaces.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.onboarding:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const OnboardingScreen(),
        );
      case RouteNames.auth:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AuthScreen(),
        );
      case RouteNames.connections:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ConnectionsScreen(),
        );
      case RouteNames.notifications:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const NotificationCenterScreen(),
        );
      case RouteNames.messages:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ConversationsScreen(),
        );
      case RouteNames.chat:
        final args = settings.arguments;
        if (args is Map<String, dynamic> && args['conversationId'] is String) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => ChatScreen(
              conversationId: args['conversationId'] as String,
              title: (args['title'] as String?) ?? 'Chat',
              isEmergency: args['isEmergency'] == true,
            ),
          );
        }
        return _notFoundRoute(settings, 'Missing conversation identifier.');
      case RouteNames.roleSelection:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const RoleSelectionScreen(),
        );
      case RouteNames.wearerHome:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WearerHomeScreen(),
        );
      case RouteNames.wearerSettings:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const WearerSettingsScreen(),
        );
      case RouteNames.emergencyContactHome:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const EmergencyContactHomeScreen(),
        );
      case RouteNames.contactSettings:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ContactSettingsScreen(),
        );
      case RouteNames.devicePairing:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DevicePairingScreen(),
        );
      case RouteNames.deviceManagement:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const DeviceManagementScreen(),
        );
      case RouteNames.alertDetail:
        final alertId = settings.arguments;
        if (alertId is String && alertId.isNotEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => AlertDetailScreen(alertId: alertId),
          );
        }
        return _notFoundRoute(settings, 'Missing alert identifier.');
      default:
        return _notFoundRoute(
          settings,
          'No route defined for "${settings.name}".',
        );
    }
  }

  static Route<dynamic> _notFoundRoute(RouteSettings settings, String message) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Page Not Found')),
        body: Center(
          child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}
