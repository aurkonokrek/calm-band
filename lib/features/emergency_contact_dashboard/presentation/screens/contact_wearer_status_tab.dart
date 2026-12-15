import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';

/// Emergency Contact tab aligned with Direction C: gradient wearer status
/// hero surface, active-alert indicator, and explicit unavailable-metrics table.
class ContactWearerStatusTab extends ConsumerWidget {
  const ContactWearerStatusTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final config = ref.watch(detectionConfigProvider);
    final wearable = ref.watch(wearableStateProvider);
    final alertFeed = ref.watch(alertsProvider);

    final reading = wearable.latestReading;
    final status = wearable.status;
    final activeCount = alertFeed.activeAlerts.length;
    final hrColor = StatusColorUtils.forStressLevel(
      reading.stressLevel,
      brightness: theme.brightness,
    );
    final connectionColor = status.isStreaming
        ? StatusColorUtils.success(theme.brightness)
        : StatusColorUtils.neutral(theme);
    final alertColor = activeCount > 0
        ? StatusColorUtils.critical(theme.brightness)
        : StatusColorUtils.success(theme.brightness);
    final accent =
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);

    return ResponsiveContentContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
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
                        accent.withValues(alpha: 0.16),
                        const Color(0xFF0F181D),
                      ]
                    : [
                        accent.withValues(alpha: 0.10),
                        Colors.white,
                      ],
              ),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.28 : 0.20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.16),
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: accent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Linked Wearer (Prototype)',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${status.deviceName} • Single-session simulated view',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: StatusBadge(
                        label: status.connectionState.label,
                        color: connectionColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Latest Simulated Heart Rate',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${reading.heartRateBpm}',
                                style: AppTypography.numeric(
                                  TextStyle(
                                    fontSize: 42,
                                    height: 1.0,
                                    fontWeight: FontWeight.w700,
                                    color: hrColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'BPM',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: reading.stressLevel.label,
                      color: hrColor,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Last simulated sample: ${DateTimeUtils.formatTimeWithSeconds(reading.timestamp)}',
                  style: AppTypography.numeric(
                    (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
                        .copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'High heart rate alone does not indicate a panic episode or medical emergency.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: alertColor.withValues(alpha: isDark ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: alertColor.withValues(alpha: 0.30)),
            ),
            child: Row(
              children: [
                Icon(
                  activeCount > 0
                      ? Icons.notifications_active_outlined
                      : Icons.verified_user_outlined,
                  color: alertColor,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeCount > 0
                            ? '$activeCount Active Simulated Alert(s)'
                            : 'No Active Alerts',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        activeCount > 0
                            ? 'Open the Alerts tab to inspect, acknowledge, or resolve active alerts.'
                            : 'Total simulated alert records in session: ${alertFeed.alerts.length}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(
            title: 'Sensor & Context Availability',
            subtitle: 'Unavailable metrics are never presented as live data',
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF111A20)
                  : theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              children: [
                _MetricAvailabilityRow(
                  label: 'Heart Rate (BPM)',
                  statusLabel: 'Simulated Live',
                  color: StatusColorUtils.info(theme.brightness),
                ),
                const Divider(height: 16),
                _MetricAvailabilityRow(
                  label: 'HRV (ms)',
                  statusLabel:
                      config.supportsHrv ? 'Supported' : 'Unavailable',
                  color: StatusColorUtils.neutral(theme),
                ),
                const Divider(height: 16),
                _MetricAvailabilityRow(
                  label: 'GSR / Electrodermal',
                  statusLabel:
                      config.supportsGsr ? 'Supported' : 'Unavailable',
                  color: StatusColorUtils.neutral(theme),
                ),
                const Divider(height: 16),
                _MetricAvailabilityRow(
                  label: 'Skin Temperature',
                  statusLabel:
                      config.supportsSkinTemp ? 'Supported' : 'Unavailable',
                  color: StatusColorUtils.neutral(theme),
                ),
                const Divider(height: 16),
                _MetricAvailabilityRow(
                  label: 'GPS / Location',
                  statusLabel: 'Unavailable',
                  color: StatusColorUtils.neutral(theme),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricAvailabilityRow extends StatelessWidget {
  const _MetricAvailabilityRow({
    required this.label,
    required this.statusLabel,
    required this.color,
  });

  final String label;
  final String statusLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        StatusBadge(label: statusLabel, color: color),
      ],
    );
  }
}
