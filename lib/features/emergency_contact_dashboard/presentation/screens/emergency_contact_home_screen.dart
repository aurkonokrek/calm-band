import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../core/widgets/theme_mode_toggle_button.dart';
import 'contact_alerts_tab.dart';
import 'contact_wearer_status_tab.dart';

/// Complete Phase 2 Emergency Contact workspace for reviewing simulated
/// incoming alerts, acknowledging/resolving them, and checking wearer status.
class EmergencyContactHomeScreen extends ConsumerStatefulWidget {
  const EmergencyContactHomeScreen({super.key});

  @override
  ConsumerState<EmergencyContactHomeScreen> createState() =>
      _EmergencyContactHomeScreenState();
}

class _EmergencyContactHomeScreenState
    extends ConsumerState<EmergencyContactHomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final alertFeed = ref.watch(alertsProvider);
    final unacknowledgedCount = alertFeed.unacknowledgedAlerts.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Contact Workspace'),
        actions: [
          IconButton(
            tooltip: 'Contact Settings',
            onPressed: () => Navigator.of(context).pushNamed(
              RouteNames.contactSettings,
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          const ThemeModeToggleButton(),
          TextButton.icon(
            onPressed: () => Navigator.of(context).pushReplacementNamed(
              RouteNames.wearerHome,
            ),
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Switch Role'),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            ContactAlertsTab(),
            ContactWearerStatusTab(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unacknowledgedCount > 0,
              label: Text('$unacknowledgedCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unacknowledgedCount > 0,
              label: Text('$unacknowledgedCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_search_outlined),
            selectedIcon: Icon(Icons.person_search),
            label: 'Wearer Status',
          ),
        ],
      ),
    );
  }
}
