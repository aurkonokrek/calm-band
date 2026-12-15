import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/clinical_empty_state.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../domain/entities/stress_alert.dart';
import '../../../alerts/presentation/widgets/alert_summary_card.dart';

/// Emergency Contact alert inbox aligned with Direction C: gradient overview
/// surface, contact/active filter chips, and timeline-based alert feed.
class ContactAlertsTab extends ConsumerStatefulWidget {
  const ContactAlertsTab({super.key});

  @override
  ConsumerState<ContactAlertsTab> createState() => _ContactAlertsTabState();
}

class _ContactAlertsTabState extends ConsumerState<ContactAlertsTab> {
  String? _selectedContactFilterId;
  late bool _activeOnly;

  @override
  void initState() {
    super.initState();
    _activeOnly = ref.read(contactDefaultActiveOnlyProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alertFeed = ref.watch(alertsProvider);
    final contacts = ref.watch(emergencyContactsProvider);

    ref.listen<bool>(contactDefaultActiveOnlyProvider, (_, next) {
      if (mounted && _activeOnly != next) {
        setState(() => _activeOnly = next);
      }
    });

    final filterContactId = contacts.any((c) => c.id == _selectedContactFilterId)
        ? _selectedContactFilterId
        : null;

    final filteredAlerts = alertFeed.alerts.where((alert) {
      if (_activeOnly && !alert.isActiveForContacts) {
        return false;
      }
      if (filterContactId != null &&
          !alert.notifiedContactIds.contains(filterContactId)) {
        return false;
      }
      return true;
    }).toList();

    final unacknowledged = filteredAlerts
        .where((a) => a.status == AlertStatus.dispatched)
        .toList();
    final acknowledgedCount = filteredAlerts
        .where((a) => a.status == AlertStatus.acknowledgedByContact)
        .length;
    final resolvedCount = filteredAlerts
        .where((a) => a.status == AlertStatus.resolved)
        .length;

    final ackContactId = filterContactId ??
        (contacts.isNotEmpty ? contacts.first.id : 'contact-prototype');
    final hasActiveFilters = filterContactId != null || _activeOnly;

    final overviewAccent = unacknowledged.isNotEmpty
        ? StatusColorUtils.critical(theme.brightness)
        : (isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB));

    return ResponsiveContentContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          _ContactOverviewSurface(
            totalShown: filteredAlerts.length,
            totalAll: alertFeed.alerts.length,
            unacknowledgedCount: unacknowledged.length,
            acknowledgedCount: acknowledgedCount,
            resolvedCount: resolvedCount,
            accentColor: overviewAccent,
          ),
          if (unacknowledged.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _UnacknowledgedBanner(count: unacknowledged.length),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('All Contacts'),
                selected: filterContactId == null,
                onSelected: (_) {
                  setState(() => _selectedContactFilterId = null);
                },
              ),
              ...contacts.map(
                (contact) => ChoiceChip(
                  label: Text('As ${contact.name}'),
                  selected: filterContactId == contact.id,
                  onSelected: (_) {
                    setState(() => _selectedContactFilterId = contact.id);
                  },
                ),
              ),
              FilterChip(
                label: const Text('Active Only'),
                selected: _activeOnly,
                onSelected: (selected) {
                  setState(() => _activeOnly = selected);
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (filteredAlerts.isEmpty)
            ClinicalEmptyState(
              icon: Icons.shield_outlined,
              title: hasActiveFilters
                  ? 'No Matching Simulated Alerts'
                  : 'No Simulated Alerts to Display',
              message: hasActiveFilters
                  ? 'No alerts match the selected contact or active-status filter.'
                  : 'Switch to the Wearer workspace to trigger a simulated panic detection event or hold Manual SOS.',
              action: hasActiveFilters
                  ? OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _selectedContactFilterId = null;
                          _activeOnly = false;
                        });
                      },
                      child: const Text('Clear Filters'),
                    )
                  : null,
            )
          else
            ...List.generate(filteredAlerts.length, (index) {
              final alert = filteredAlerts[index];
              final isLast = index == filteredAlerts.length - 1;
              return _ContactTimelineEntry(
                alert: alert,
                isLast: isLast,
                child: AlertSummaryCard(
                  alert: alert,
                  contacts: contacts,
                  onTap: () => Navigator.of(context).pushNamed(
                    RouteNames.alertDetail,
                    arguments: alert.id,
                  ),
                  trailingActions: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (alert.status == AlertStatus.dispatched)
                        FilledButton.icon(
                          onPressed: () {
                            ref
                                .read(alertsProvider.notifier)
                                .acknowledgeAlert(
                                  alertId: alert.id,
                                  contactId: ackContactId,
                                );
                          },
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 18,
                          ),
                          label: const Text('Acknowledge'),
                        ),
                      if (alert.status == AlertStatus.dispatched ||
                          alert.status == AlertStatus.acknowledgedByContact)
                        OutlinedButton.icon(
                          onPressed: () {
                            ref
                                .read(alertsProvider.notifier)
                                .resolveAlert(alert.id);
                          },
                          icon: const Icon(Icons.task_alt_rounded, size: 18),
                          label: const Text('Resolve'),
                        ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pushNamed(
                          RouteNames.alertDetail,
                          arguments: alert.id,
                        ),
                        child: const Text('Details'),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ContactOverviewSurface extends StatelessWidget {
  const _ContactOverviewSurface({
    required this.totalShown,
    required this.totalAll,
    required this.unacknowledgedCount,
    required this.acknowledgedCount,
    required this.resolvedCount,
    required this.accentColor,
  });

  final int totalShown;
  final int totalAll;
  final int unacknowledgedCount;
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
                  unacknowledgedCount > 0
                      ? Icons.notifications_active_outlined
                      : Icons.shield_outlined,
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
                      'Alert Inbox',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$totalShown of $totalAll simulated alert(s) • In-app only',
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
                child: _InboxMetric(
                  label: 'Needs Response',
                  count: unacknowledgedCount,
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
                  child: _InboxMetric(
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
                  child: _InboxMetric(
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

class _UnacknowledgedBanner extends StatelessWidget {
  const _UnacknowledgedBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final critical = StatusColorUtils.critical(theme.brightness);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: critical.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: critical.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined, color: critical),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$count unacknowledged simulated alert(s) waiting for contact response. Acknowledging updates this app only and does not call emergency services.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InboxMetric extends StatelessWidget {
  const _InboxMetric({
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

class _ContactTimelineEntry extends StatelessWidget {
  const _ContactTimelineEntry({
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

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 15.25,
            top: AppSpacing.md + 28,
            bottom: 0,
            child: Container(
              width: 1.5,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
        Positioned(
          left: 2,
          top: AppSpacing.md,
          child: Container(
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
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: 32 + AppSpacing.sm,
            bottom: AppSpacing.md,
          ),
          child: child,
        ),
      ],
    );
  }
}
