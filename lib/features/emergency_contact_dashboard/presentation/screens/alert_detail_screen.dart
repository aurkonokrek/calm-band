import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/stress_alert.dart';

/// Detailed view of a simulated alert for the Emergency Contact role, aligned
/// with Direction C: gradient alert hero, emergency-services disclaimer,
/// timeline, in-app delivery log, and acknowledgment / resolution controls.
class AlertDetailScreen extends ConsumerStatefulWidget {
  const AlertDetailScreen({super.key, required this.alertId});

  final String alertId;

  @override
  ConsumerState<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends ConsumerState<AlertDetailScreen> {
  String? _selectedContactId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alertFeed = ref.watch(alertsProvider);
    final contacts = ref.watch(emergencyContactsProvider);

    final alert = alertFeed.alerts
        .where((a) => a.id == widget.alertId)
        .firstOrNull;

    if (alert == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Alert Details')),
        body: const Center(
          child: Text('This simulated alert is no longer available.'),
        ),
      );
    }

    final deliveryRecords = alertFeed.notifications
        .where((n) => n.alertId == alert.id)
        .toList();

    final availableAckContacts = contacts.where((c) {
      return alert.notifiedContactIds.contains(c.id);
    }).toList();
    final ackChoices = availableAckContacts.isNotEmpty
        ? availableAckContacts
        : contacts;
    final defaultContactId = ackChoices.isNotEmpty ? ackChoices.first.id : null;
    final activeContactId = ackChoices.any((c) => c.id == _selectedContactId)
        ? _selectedContactId
        : defaultContactId;

    final isManual = alert.triggerSource == AlertTriggerSource.manualSos;
    final triggerColor = isManual
        ? StatusColorUtils.critical(theme.brightness)
        : (isDark ? AppColors.warningDark : AppColors.automaticAlertAccent);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alert Details'),
        actions: [
          if (ref.watch(authenticatedUserIdProvider) != null)
            TextButton.icon(
              onPressed: () async {
                final msgRepo = ref.read(supabaseMessagingRepositoryProvider);
                if (msgRepo == null) return;
                try {
                  final convId = await msgRepo.getOrCreateEmergencyConversation(
                    alert.id,
                  );
                  if (!context.mounted) return;
                  await Navigator.of(context).pushNamed(
                    RouteNames.chat,
                    arguments: <String, dynamic>{
                      'conversationId': convId,
                      'title': 'Emergency Chat',
                      'isEmergency': true,
                    },
                  );
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Unable to open emergency chat right now.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Message Wearer'),
            ),
        ],
      ),
      body: SafeArea(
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
                            triggerColor.withValues(alpha: 0.16),
                            const Color(0xFF0F181D),
                          ]
                        : [triggerColor.withValues(alpha: 0.10), Colors.white],
                  ),
                  border: Border.all(
                    color: triggerColor.withValues(alpha: isDark ? 0.30 : 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        StatusBadge(
                          label: alert.triggerSource.label,
                          color: triggerColor,
                          icon: isManual
                              ? Icons.sos_rounded
                              : Icons.notification_important_outlined,
                        ),
                        StatusBadge(
                          label: alert.status.label,
                          color: StatusColorUtils.forAlertStatus(
                            alert.status,
                            theme,
                          ),
                        ),
                        if (alert.isSimulated)
                          StatusBadge(
                            label: 'Simulated In-App',
                            color: theme.colorScheme.secondary,
                            icon: Icons.science_outlined,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      alert.note ?? 'Simulated alert triggered.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Wearer: Linked Wearer (Prototype)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (alert.triggerReading != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      const Divider(height: 1),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Wearer Heart-Rate Snapshot (Context Only)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${alert.triggerReading!.heartRateBpm} BPM (${alert.triggerReading!.stressLevel.label})',
                        style: AppTypography.numeric(
                          (theme.textTheme.headlineSmall ??
                                  const TextStyle(fontSize: 22))
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Elevated heart rate alone is not proof of a panic attack or a medical diagnosis.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _EmergencyServicesDisclaimer(),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(title: 'Alert Timeline'),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF111A20)
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TimelineRow(
                      label: 'Created',
                      value: DateTimeUtils.formatDateAndTime(alert.createdAt),
                    ),
                    if (alert.dispatchedAt != null)
                      _TimelineRow(
                        label: 'Simulated In-App Dispatch',
                        value: DateTimeUtils.formatDateAndTime(
                          alert.dispatchedAt!,
                        ),
                      ),
                    if (alert.acknowledgedAt != null)
                      _TimelineRow(
                        label: 'Acknowledged',
                        value: DateTimeUtils.formatDateAndTime(
                          alert.acknowledgedAt!,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(title: 'Simulated In-App Delivery Log'),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF111A20)
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
                child: deliveryRecords.isEmpty
                    ? Text(
                        'No registered contacts matched the notification preferences for this alert type.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Column(
                        children: deliveryRecords
                            .map(
                              (record) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.mark_chat_read_outlined,
                                      size: 18,
                                      color: StatusColorUtils.info(
                                        theme.brightness,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        '${record.contactName} (${record.contactRelationship}) — ${record.channelLabel}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ),
              if (alert.status == AlertStatus.dispatched ||
                  alert.status == AlertStatus.acknowledgedByContact) ...[
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(
                  title: 'Contact Response Actions',
                  subtitle:
                      'Updates alert status inside this prototype session only',
                ),
                const SizedBox(height: AppSpacing.sm),
                if (alert.status == AlertStatus.dispatched &&
                    ackChoices.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: activeContactId,
                    decoration: const InputDecoration(
                      labelText: 'Acknowledge As Contact',
                    ),
                    items: ackChoices
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.name} (${c.relationship})'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() => _selectedContactId = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: activeContactId == null
                          ? null
                          : () {
                              ref
                                  .read(alertsProvider.notifier)
                                  .acknowledgeAlert(
                                    alertId: alert.id,
                                    contactId: activeContactId,
                                  );
                            },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Acknowledge Alert'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(alertsProvider.notifier).resolveAlert(alert.id);
                    },
                    icon: const Icon(Icons.task_alt_rounded),
                    label: const Text('Mark Resolved'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmergencyServicesDisclaimer extends StatelessWidget {
  const _EmergencyServicesDisclaimer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final infoColor = StatusColorUtils.info(theme.brightness);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: infoColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: infoColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: infoColor, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Acknowledging or resolving an alert does not contact emergency services. If someone is in immediate danger, contact local emergency services directly.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.numeric(
              (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
