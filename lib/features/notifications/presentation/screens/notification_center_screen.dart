import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';

/// Persistent Notification Center displaying connection requests,
/// emergency alerts, and acknowledgements from `public.notifications`.
class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authenticatedUserIdProvider);
    final repo = ref.watch(supabaseNotificationCenterRepositoryProvider);
    final notificationsAsync = ref.watch(notificationsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (userId != null && repo != null)
            TextButton(
              onPressed: () => repo.markAllAsRead(userId),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: userId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Sign in to view your persistent Notification Center.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : notificationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Unable to load notifications right now. Check your connection and try again.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No notifications yet. Connection requests and emergency alerts will appear here.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      leading: Icon(
                        item.isRead
                            ? Icons.notifications_none
                            : Icons.notifications_active,
                        color: item.isRead
                            ? null
                            : Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: item.isRead
                              ? FontWeight.normal
                              : FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(item.body),
                      trailing: item.isRead
                          ? null
                          : const Icon(Icons.circle, size: 10),
                      onTap: () async {
                        if (!item.isRead && repo != null) {
                          await repo.markAsRead(item.id);
                        }
                        if (!context.mounted) return;
                        if (item.route == RouteNames.connections) {
                          Navigator.of(context)
                              .pushNamed(RouteNames.connections);
                        } else if (item.route == RouteNames.alertDetail &&
                            item.referenceId != null) {
                          Navigator.of(context).pushNamed(
                            RouteNames.alertDetail,
                            arguments: item.referenceId,
                          );
                        }
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}
