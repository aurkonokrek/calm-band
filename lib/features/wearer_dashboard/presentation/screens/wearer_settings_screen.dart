import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/account_settings_section.dart';
import '../../../../core/widgets/notification_settings_section.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../../core/widgets/simulation_banner.dart';

/// Wearer Settings screen organizing functional monitoring, emergency/SOS,
/// device management/pairing, appearance, and application information.
class WearerSettingsScreen extends ConsumerWidget {
  const WearerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final config = ref.watch(detectionConfigProvider);
    final wearable = ref.watch(wearableStateProvider);
    final contacts = ref.watch(emergencyContactsProvider);
    final themeMode = ref.watch(themeModeProvider);

    final status = wearable.status;
    final sosCount = contacts.where((c) => c.canReceiveManualSos).length;
    final autoCount = contacts
        .where((c) => c.canReceiveAutomaticPanicAlerts)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Wearer Settings')),
      body: SafeArea(
        child: ResponsiveContentContainer(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const SimulationBanner(
                compact: true,
                title: 'Prototype Settings (Local Session)',
              ),
              const SizedBox(height: AppSpacing.lg),
              const AccountSettingsSection(),
              const SizedBox(height: AppSpacing.lg),
              const NotificationSettingsSection(),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Safety Setup',
                children: [
                  SettingsTile(
                    icon: Icons.verified_outlined,
                    title: 'Account & Identity',
                    subtitle: ref.watch(authenticatedUserIdProvider) != null
                        ? 'Signed in • Persistent Supabase profile'
                        : SupabaseConfig.isDemoMode
                        ? 'Local Demo Mode • Sign in to sync'
                        : 'Sign in to your Calm Band account',
                    onTap: ref.watch(authenticatedUserIdProvider) == null
                        ? () => Navigator.of(context).pushNamed(RouteNames.auth)
                        : null,
                  ),
                  SettingsTile(
                    icon: Icons.contacts_outlined,
                    title: 'Emergency Contacts',
                    subtitle: contacts.isEmpty
                        ? 'No contacts configured — add a connected user'
                        : '${contacts.length} contact(s) configured',
                  ),
                  SettingsTile(
                    icon: Icons.watch_outlined,
                    title: 'Wearable Device',
                    subtitle:
                        '${status.deviceName} • ${status.connectionState.label}',
                    onTap: () =>
                        Navigator.of(context)
                            .pushNamed(RouteNames.deviceManagement),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Monitoring',
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      status.isStreaming
                          ? Icons.sensors_rounded
                          : Icons.sensors_off_outlined,
                      color: status.isStreaming
                          ? StatusColorUtils.success(theme.brightness)
                          : StatusColorUtils.neutral(theme),
                    ),
                    title: const Text('Live Telemetry Stream'),
                    subtitle: Text(
                      status.isStreaming
                          ? 'Receiving simulated ${config.samplingInterval.inSeconds}s samples'
                          : 'Simulated telemetry stream paused',
                    ),
                    value: status.isStreaming,
                    onChanged: (_) => ref
                        .read(wearableStateProvider.notifier)
                        .toggleConnection(),
                  ),
                  SettingsTile(
                    icon: Icons.timer_outlined,
                    title: 'Sampling & Alert Cooldown',
                    subtitle:
                        '${config.samplingInterval.inSeconds}s interval • ${config.alertCooldownDuration.inSeconds}s cooldown',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Emergency & SOS',
                children: [
                  SettingsTile(
                    icon: Icons.sos_rounded,
                    iconColor: StatusColorUtils.critical(theme.brightness),
                    title: 'Manual SOS Hold Duration',
                    subtitle:
                        'Requires ${(config.sosHoldDuration.inMilliseconds / 1000).toStringAsFixed(1)}s press-and-hold to prevent accidental taps',
                  ),
                  SettingsTile(
                    icon: Icons.contacts_outlined,
                    title: 'Emergency Contact Coverage',
                    subtitle:
                        '$autoCount automatic alert • $sosCount manual SOS recipient(s)',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Device',
                children: [
                  SettingsTile(
                    icon: Icons.watch_outlined,
                    title: 'Device Management',
                    subtitle:
                        '${status.deviceName} • ${status.connectionState.label}',
                    onTap: () =>
                        Navigator.of(context)
                            .pushNamed(RouteNames.deviceManagement),
                  ),
                  SettingsTile(
                    icon: Icons.link_rounded,
                    title: 'Connect Wearable (Simulated)',
                    subtitle:
                        'Run simulated ESP32 discovery & pairing workflow',
                    onTap: () =>
                        Navigator.of(context)
                            .pushNamed(RouteNames.devicePairing),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Appearance',
                children: [
                  Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theme Mode',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                                icon: Icon(Icons.brightness_auto_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                                icon: Icon(Icons.light_mode_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                                icon: Icon(Icons.dark_mode_outlined),
                              ),
                            ],
                            selected: {themeMode},
                            onSelectionChanged: (selection) {
                              ref.read(themeModeProvider.notifier).state =
                                  selection.first;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'General & Support',
                children: [
                  SettingsTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Safety Information',
                    subtitle: 'How simulated monitoring, panic detection, and SOS work',
                    onTap: () => _showHelpDialog(context),
                  ),
                  const SettingsTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Application Version',
                    subtitle: 'Calm Band • V2 Prototype (Simulated)',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help & Safety Information'),
        content: const Text(
          'This prototype simulates ESP32 heart-rate telemetry and in-app emergency alerts.\n\n'
          '• Elevated heart rate alone never proves a panic episode.\n'
          '• Manual SOS requires a 1.5-second hold and is independent of automatic detection.\n'
          '• No real hardware communication or emergency service dispatch is active.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
