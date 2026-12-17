import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../core/widgets/theme_mode_toggle_button.dart';
import 'wearer_alerts_tab.dart';
import 'wearer_contacts_tab.dart';
import 'wearer_monitor_tab.dart';

/// Complete Phase 2 Wearer workspace with simulated ESP32 monitoring,
/// alert log, and emergency contact preference management.
class WearerHomeScreen extends ConsumerStatefulWidget {
  const WearerHomeScreen({super.key});

  @override
  ConsumerState<WearerHomeScreen> createState() => _WearerHomeScreenState();
}

class _WearerHomeScreenState extends ConsumerState<WearerHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final alertFeed = ref.watch(alertsProvider);
    final activeAlertCount = alertFeed.activeAlerts.length;
    final userId = ref.watch(authenticatedUserIdProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wearer Workspace'),
        actions: [
          if (userId != null)
            IconButton(
              tooltip: 'Messages',
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.messages),
              icon: const Icon(Icons.chat_bubble_outline),
            ),
          if (userId != null)
            IconButton(
              tooltip: 'Notification Center',
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.notifications),
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text('$unreadCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          IconButton(
            tooltip: 'Wearer Settings',
            onPressed: () =>
                Navigator.of(context).pushNamed(RouteNames.wearerSettings),
            icon: const Icon(Icons.settings_outlined),
          ),
          const ThemeModeToggleButton(),
          TextButton.icon(
            onPressed: () =>
                Navigator.of(context)
                    .pushReplacementNamed(RouteNames.emergencyContactHome),
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Switch Role'),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            WearerMonitorTab(),
            WearerAlertsTab(),
            WearerContactsTab(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart),
            label: 'Monitor',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: activeAlertCount > 0,
              label: Text('$activeAlertCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: activeAlertCount > 0,
              label: Text('$activeAlertCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts),
            label: 'Contacts',
          ),
        ],
      ),
    );
  }
}
