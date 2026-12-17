import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/account_settings_section.dart';
import '../../../../core/widgets/notification_settings_section.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../../core/widgets/simulation_banner.dart';
import '../../../../domain/entities/wearable_status.dart';
import '../widgets/incoming_invitations_section.dart';

/// Emergency Contact Settings screen providing linked-wearer status context,
/// inbox filter preferences, theme mode, and emergency-services disclaimer.
class ContactSettingsScreen extends ConsumerWidget {
  const ContactSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final wearable = ref.watch(wearableStateProvider);
    final defaultActiveOnly = ref.watch(contactDefaultActiveOnlyProvider);
    final themeMode = ref.watch(themeModeProvider);

    final status = wearable.status;
    final isDisconnected =
        status.connectionState == WearableConnectionState.disconnected;

    return Scaffold(
      appBar: AppBar(title: const Text('Contact Settings')),
      body: SafeArea(
        child: ResponsiveContentContainer(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const SimulationBanner(
                compact: true,
                title: 'Emergency Contact Preferences (Local Session)',
              ),
              const SizedBox(height: AppSpacing.lg),
              const AccountSettingsSection(),
              const SizedBox(height: AppSpacing.lg),
              const NotificationSettingsSection(),
              const SizedBox(height: AppSpacing.lg),
              const IncomingInvitationsSection(),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Linked Wearer',
                children: [
                  SettingsTile(
                    icon: Icons.person_outline_rounded,
                    iconColor: StatusColorUtils.info(theme.brightness),
                    title: 'Linked Wearer (Prototype)',
                    subtitle: isDisconnected
                        ? 'No wearable connected'
                        : '${status.deviceName} • ${status.connectionState.label}',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SettingsSection(
                title: 'Alert Inbox Preferences',
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.filter_alt_outlined),
                    title: const Text('Default to Active Alerts Only'),
                    subtitle: const Text(
                      'Start the Emergency Contact inbox filtered to active alerts',
                    ),
                    value: defaultActiveOnly,
                    onChanged: (value) {
                      ref
                              .read(contactDefaultActiveOnlyProvider.notifier)
                              .state =
                          value;
                    },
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
                    title: 'Responder Guidance & Disclaimer',
                    subtitle: 'Acknowledging alerts updates this app only and does not call emergency services',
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
        title: const Text('Responder Guidance'),
        content: const Text(
          'This workspace receives simulated in-app alerts from the Wearer workspace in the same prototype session.\n\n'
          '• Acknowledging or resolving an alert does NOT contact emergency services (911/ambulance).\n'
          '• High heart rate alone does not prove a panic episode.\n'
          '• In a real emergency, contact local emergency services directly.',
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
