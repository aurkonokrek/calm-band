import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/wearable_status.dart';

/// Direction C Device Management screen displaying simulated wearable status,
/// device identity, battery/last-connected availability, and connection actions.
class DeviceManagementScreen extends ConsumerWidget {
  const DeviceManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wearable = ref.watch(wearableStateProvider);
    final status = wearable.status;

    final isDisconnected =
        status.connectionState == WearableConnectionState.disconnected;
    final connectionColor = status.isStreaming
        ? StatusColorUtils.success(theme.brightness)
        : (isDisconnected
              ? StatusColorUtils.critical(theme.brightness)
              : StatusColorUtils.warning(theme.brightness));

    return Scaffold(
      appBar: AppBar(title: const Text('Device Management')),
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.6),
                  radius: 1.05,
                  colors: [
                    connectionColor.withValues(alpha: isDark ? 0.14 : 0.08),
                    theme.colorScheme.surface,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ResponsiveContentContainer(
              child: ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                connectionColor.withValues(alpha: 0.16),
                                const Color(0xFF0F181D),
                              ]
                            : [
                                connectionColor.withValues(alpha: 0.09),
                                Colors.white,
                              ],
                      ),
                      border: Border.all(
                        color: connectionColor.withValues(
                          alpha: isDark ? 0.30 : 0.22,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: connectionColor.withValues(alpha: 0.16),
                                border: Border.all(
                                  color: connectionColor.withValues(
                                    alpha: 0.40,
                                  ),
                                ),
                              ),
                              child: Icon(
                                isDisconnected
                                    ? Icons.watch_off_outlined
                                    : Icons.watch_outlined,
                                color: connectionColor,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isDisconnected
                                        ? 'No device connected'
                                        : status.deviceName,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusBadge(
                                    label: status.connectionState.label,
                                    color: connectionColor,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: isDisconnected
                                  ? FilledButton.icon(
                                      onPressed: () => ref
                                          .read(wearableStateProvider.notifier)
                                          .reconnectDevice(),
                                      icon: const Icon(Icons.refresh_rounded),
                                      label: const Text('Reconnect'),
                                    )
                                  : OutlinedButton.icon(
                                      onPressed: () => ref
                                          .read(wearableStateProvider.notifier)
                                          .disconnectDevice(),
                                      icon: const Icon(Icons.link_off_rounded),
                                      label: const Text('Disconnect'),
                                    ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () =>
                                    Navigator.of(context)
                                        .pushNamed(RouteNames.devicePairing),
                                icon: const Icon(Icons.add_link_rounded),
                                label: const Text('Pair Device'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SettingsSection(
                    title: 'Device Information',
                    children: [
                      SettingsTile(
                        icon: Icons.badge_outlined,
                        title: 'Device Name',
                        subtitle: status.deviceName,
                      ),
                      SettingsTile(
                        icon: Icons.tag_rounded,
                        title: 'Device Identifier',
                        subtitle: status.deviceId ?? 'Unavailable',
                      ),
                      SettingsTile(
                        icon: Icons.battery_std_outlined,
                        title: 'Battery Status',
                        subtitle: isDisconnected
                            ? 'Unavailable (device disconnected)'
                            : '${status.batteryPercent}% (Simulated)',
                      ),
                      SettingsTile(
                        icon: Icons.schedule_outlined,
                        title: 'Last Connected',
                        subtitle: status.lastConnectedAt != null
                            ? DateTimeUtils.formatDateAndTime(
                                status.lastConnectedAt!,
                              )
                            : 'Unavailable',
                      ),
                      SettingsTile(
                        icon: Icons.cable_outlined,
                        title: 'Communication Protocol',
                        subtitle:
                            '${status.transportType.label} (ESP32 protocol unconfirmed)',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
