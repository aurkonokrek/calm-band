import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/clinical_empty_state.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../domain/entities/stress_alert.dart';
import '../../../alerts/presentation/widgets/alert_summary_card.dart';

/// Filter options for Wearer alert history.
enum WearerAlertFilter {
  all(label: 'All'),
  automaticPanic(label: 'Automatic Panic'),
  manualSos(label: 'Manual SOS'),
  active(label: 'Active'),
  acknowledged(label: 'Acknowledged'),
  resolved(label: 'Resolved');

  const WearerAlertFilter({required this.label});
  final String label;
}

/// Real-time health and safety alert timeline for the Wearer workspace,
/// distinguishing Automatic Panic Detection from Manual SOS across all 6 filters.
class WearerAlertsTab extends ConsumerStatefulWidget {
  const WearerAlertsTab({super.key});

  @override
  ConsumerState<WearerAlertsTab> createState() => _WearerAlertsTabState();
}

class _WearerAlertsTabState extends ConsumerState<WearerAlertsTab> {
  WearerAlertFilter _selectedFilter = WearerAlertFilter.all;

  bool _matchesFilter(StressAlert alert) {
    return switch (_selectedFilter) {
      WearerAlertFilter.all => true,
      WearerAlertFilter.automaticPanic =>
        alert.triggerSource == AlertTriggerSource.automaticPanicDetection,
      WearerAlertFilter.manualSos =>
        alert.triggerSource == AlertTriggerSource.manualSos,
      WearerAlertFilter.active => alert.isActiveForContacts,
      WearerAlertFilter.acknowledged =>
        alert.status == AlertStatus.acknowledgedByContact,
      WearerAlertFilter.resolved => alert.status == AlertStatus.resolved,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alertFeed = ref.watch(alertsProvider);
    final contacts = ref.watch(emergencyContactsProvider);

    final allAlerts = alertFeed.alerts;
    final filteredAlerts = allAlerts.where(_matchesFilter).toList();

    final activeCount =
        allAlerts.where((a) => a.status == AlertStatus.dispatched).length;
    final acknowledgedCount = allAlerts
        .where((a) => a.status == AlertStatus.acknowledgedByContact)
        .length;
    final resolvedCount =
        allAlerts.where((a) => a.status == AlertStatus.resolved).length;

    final overviewAccent = activeCount > 0
        ? StatusColorUtils.critical(theme.brightness)
        : (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488));

    return ResponsiveContentContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          _AlertOverviewSurface(
            totalCount: allAlerts.length,
            activeCount: activeCount,
            acknowledgedCount: acknowledgedCount,
            resolvedCount: resolvedCount,
            accentColor: overviewAccent,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: WearerAlertFilter.values.map((filter) {
              return ChoiceChip(
                label: Text(filter.label),
                selected: _selectedFilter == filter,
                onSelected: (_) {
                  setState(() => _selectedFilter = filter);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (allAlerts.isEmpty)
            const ClinicalEmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: 'No Simulated Alerts Yet',
              message:
                  'Use "Trigger Simulated Panic Detection" or hold Manual SOS on the Monitor tab to generate a simulated alert.',
            )
          else if (filteredAlerts.isEmpty)
            ClinicalEmptyState(
              icon: Icons.filter_list_off_rounded,
              title: 'No ${_selectedFilter.label} Alerts',
              message:
                  'No recorded alerts match the "${_selectedFilter.label}" filter.',
              action: OutlinedButton(
                onPressed: () {
                  setState(() => _selectedFilter = WearerAlertFilter.all);
                },
                child: const Text('Show All Alerts'),
              ),
            )
          else
            ...List.generate(filteredAlerts.length, (index) {
              final alert = filteredAlerts[index];
              final isLast = index == filteredAlerts.length - 1;
              return _TimelineAlertEntry(
                alert: alert,
                isLast: isLast,
                child: AlertSummaryCard(
                  alert: alert,
                  contacts: contacts,
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AlertOverviewSurface extends StatelessWidget {
  const _AlertOverviewSurface({
    required this.totalCount,
    required this.activeCount,
    required this.acknowledgedCount,
    required this.resolvedCount,
    required this.accentColor,
  });

  final int totalCount;
  final int activeCount;
  final int acknowledgedCount;
  final int resolvedCount;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  accentColor.withValues(alpha: 0.16),
                  const Color(0xFF0F181D),
                ]
              : [
                  accentColor.withValues(alpha: 0.10),
                  Colors.white,
                ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.28 : 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.16),
                ),
                child: Icon(
                  activeCount > 0
                      ? Icons.notifications_active_outlined
                      : Icons.verified_user_outlined,
                  size: 18,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeCount > 0
                          ? '$activeCount Active Simulated Alert(s)'
                          : 'Safety Timeline',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$totalCount simulated event(s) in this session',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _OverviewStat(
                  label: 'Active',
                  count: activeCount,
                  color: StatusColorUtils.critical(theme.brightness),
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.colorScheme.outlineVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: _OverviewStat(
                    label: 'Acknowledged',
                    count: acknowledgedCount,
                    color: StatusColorUtils.info(theme.brightness),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.colorScheme.outlineVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: _OverviewStat(
                    label: 'Resolved',
                    count: resolvedCount,
                    color: StatusColorUtils.success(theme.brightness),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewStat extends StatelessWidget {
  const _OverviewStat({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: AppTypography.numeric(
            (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 16))
                .copyWith(
              fontWeight: FontWeight.w700,
              color: count > 0 ? color : theme.colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TimelineAlertEntry extends StatelessWidget {
  const _TimelineAlertEntry({
    required this.alert,
    required this.isLast,
    required this.child,
  });

  final StressAlert alert;
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isManual = alert.triggerSource == AlertTriggerSource.manualSos;
    final nodeColor = isManual
        ? StatusColorUtils.critical(theme.brightness)
        : (theme.brightness == Brightness.dark
            ? AppColors.warningDark
            : AppColors.automaticAlertAccent);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor.withValues(alpha: 0.16),
                    border: Border.all(
                      color: nodeColor.withValues(alpha: 0.6),
                      width: 1.4,
                    ),
                  ),
                  child: Icon(
                    isManual
                        ? Icons.sos_rounded
                        : Icons.notification_important_outlined,
                    size: 15,
                    color: nodeColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.65),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
