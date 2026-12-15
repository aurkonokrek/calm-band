import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/emergency_contact.dart';
import '../../../../domain/entities/stress_alert.dart';

/// Shared card presenting a [StressAlert] with clear distinction between
/// automatic panic-detection alerts, manual SOS, and acknowledgment status.
class AlertSummaryCard extends StatelessWidget {
  const AlertSummaryCard({
    super.key,
    required this.alert,
    required this.contacts,
    this.onTap,
    this.trailingActions,
  });

  final StressAlert alert;
  final List<EmergencyContact> contacts;
  final VoidCallback? onTap;
  final Widget? trailingActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final triggerColor = _triggerColor(alert.triggerSource);
    final statusColor = StatusColorUtils.forAlertStatus(alert.status, theme);
    final targetNames = _resolveContactNames(alert.notifiedContactIds);
    final acknowledgedBy = _resolveAckContactName(
      alert.acknowledgedByContactId,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    label: alert.triggerSource.label,
                    color: triggerColor,
                    icon: alert.triggerSource == AlertTriggerSource.manualSos
                        ? Icons.sos_rounded
                        : Icons.notification_important_outlined,
                  ),
                  StatusBadge(
                    label: alert.status.label,
                    color: statusColor,
                  ),
                  if (alert.isSimulated)
                    StatusBadge(
                      label: 'Simulated In-App',
                      color: theme.colorScheme.secondary,
                      icon: Icons.science_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      DateTimeUtils.formatDateAndTime(alert.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (alert.triggerReading != null)
                    Text(
                      '${alert.triggerReading!.heartRateBpm} BPM snapshot',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              if (alert.note != null && alert.note!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  alert.note!,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                targetNames.isEmpty
                    ? 'No contacts matched notification preferences.'
                    : 'Simulated recipients: ${targetNames.join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (acknowledgedBy != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Acknowledged by $acknowledgedBy'
                  '${alert.acknowledgedAt != null ? ' at ${DateTimeUtils.formatTimeWithSeconds(alert.acknowledgedAt!)}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.contactAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (trailingActions != null) ...[
                const SizedBox(height: 12),
                trailingActions!,
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<String> _resolveContactNames(List<String> ids) {
    final map = {for (final c in contacts) c.id: c.name};
    return ids.map((id) => map[id] ?? id).toList();
  }

  String? _resolveAckContactName(String? contactId) {
    if (contactId == null) return null;
    for (final c in contacts) {
      if (c.id == contactId) return c.name;
    }
    return contactId;
  }

  Color _triggerColor(AlertTriggerSource source) {
    return switch (source) {
      AlertTriggerSource.manualSos => AppColors.sosCritical,
      AlertTriggerSource.automaticPanicDetection =>
        AppColors.automaticAlertAccent,
      AlertTriggerSource.confirmedStressPrompt =>
        AppColors.possiblePanicIndicator,
    };
  }
}
