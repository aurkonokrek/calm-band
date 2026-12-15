import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/biometric_reading.dart';
import '../../../../domain/entities/stress_alert.dart';
import '../../../../domain/entities/wearable_status.dart';
import '../widgets/heart_rate_sparkline.dart';
import '../widgets/manual_sos_button.dart';

/// Redesigned Wearer Monitor screen inspired by modern wearable wellness apps:
/// sleek device header strip, hero radial heart-rate ring + flowing waveform,
/// clear panic-state indicator, unmistakable Manual SOS bar, and simulation controls.
class WearerMonitorTab extends ConsumerWidget {
  const WearerMonitorTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final config = ref.watch(detectionConfigProvider);
    final wearable = ref.watch(wearableStateProvider);
    final alertFeed = ref.watch(alertsProvider);
    final contacts = ref.watch(emergencyContactsProvider);

    final reading = wearable.latestReading;
    final status = wearable.status;
    final latestDetection = wearable.latestDetectionEvent;
    final activeAlertCount = alertFeed.activeAlerts.length;
    final latestAlert =
        alertFeed.alerts.isNotEmpty ? alertFeed.alerts.first : null;

    final hrColor = _wellnessAccentForState(
      scenario: status.scenario,
      stressLevel: reading.stressLevel,
      brightness: theme.brightness,
    );

    return ResponsiveContentContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          _WearableHeaderStrip(
            status: status,
            onToggleConnection: () =>
                ref.read(wearableStateProvider.notifier).toggleConnection(),
          ),
          if (activeAlertCount > 0) ...[
            const SizedBox(height: AppSpacing.md),
            _ActiveAlertBanner(activeAlertCount: activeAlertCount),
          ],
          const SizedBox(height: AppSpacing.md),
          _HeroTelemetrySurface(
            reading: reading,
            recentReadings: wearable.recentReadings,
            accentColor: hrColor,
            isStreaming: status.isStreaming,
          ),
          const SizedBox(height: AppSpacing.md),
          _PanicDetectionStrip(
            scenario: status.scenario,
            reading: reading,
            latestDetectionSummary: latestDetection?.triggerSummary,
            latestDetectionTime: latestDetection?.detectedAt,
          ),
          const SizedBox(height: AppSpacing.lg),
          ManualSosButton(
            holdDuration: config.sosHoldDuration,
            onSosTriggered: () {
              ref.read(alertsProvider.notifier).triggerManualSos(
                    latestReading: reading,
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Simulated Manual SOS created for eligible emergency contacts (in-app only).',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          _ReadinessSummaryStrip(
            latestAlert: latestAlert,
            activeAlertCount: activeAlertCount,
            autoContactCount:
                contacts.where((c) => c.canReceiveAutomaticPanicAlerts).length,
            sosContactCount:
                contacts.where((c) => c.canReceiveManualSos).length,
          ),
          const SizedBox(height: AppSpacing.lg),
          _SimulationControlPanel(
            scenario: status.scenario,
            onSelectScenario: (scenario) =>
                ref.read(wearableStateProvider.notifier).setScenario(scenario),
            onTriggerPanic: () {
              ref
                  .read(wearableStateProvider.notifier)
                  .triggerSimulatedPanicDetection();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Simulated panic-detection event triggered. In-app alert automatically created.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Color _wellnessAccentForState({
    required WearableSimulationScenario scenario,
    required PhysiologicalStressLevel stressLevel,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    if (scenario == WearableSimulationScenario.panicPattern) {
      return isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    }
    if (scenario == WearableSimulationScenario.elevatedNonPanic ||
        stressLevel == PhysiologicalStressLevel.elevated ||
        stressLevel == PhysiologicalStressLevel.high) {
      return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    }
    return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
  }
}

class _WearableHeaderStrip extends StatelessWidget {
  const _WearableHeaderStrip({
    required this.status,
    required this.onToggleConnection,
  });

  final WearableStatus status;
  final VoidCallback onToggleConnection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isStreaming = status.isStreaming;
    final stateColor = isStreaming
        ? StatusColorUtils.success(theme.brightness)
        : StatusColorUtils.neutral(theme);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF121C22)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stateColor,
                  boxShadow: isStreaming
                      ? [
                          BoxShadow(
                            color: stateColor.withValues(alpha: 0.45),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.deviceName,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      '${status.connectionState.label} • ${status.batteryPercent}% (sim)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: onToggleConnection,
            icon: Icon(
              isStreaming
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              size: 18,
            ),
            label: Text(isStreaming ? 'Pause Stream' : 'Resume Stream'),
          ),
        ],
      ),
    );
  }
}

class _HeroTelemetrySurface extends StatelessWidget {
  const _HeroTelemetrySurface({
    required this.reading,
    required this.recentReadings,
    required this.accentColor,
    required this.isStreaming,
  });

  final BiometricReading reading;
  final List<BiometricReading> recentReadings;
  final Color accentColor;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress =
        ((reading.heartRateBpm - 45) / (170 - 45)).clamp(0.08, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  accentColor.withValues(alpha: 0.14),
                  const Color(0xFF0F181D),
                ]
              : [
                  accentColor.withValues(alpha: 0.10),
                  Colors.white,
                ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.25 : 0.18),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.sensors_rounded,
                size: 16,
                color: accentColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Simulated Heart-Rate Telemetry',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: StatusBadge(
                  label: reading.stressLevel.label,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: 196,
            height: 176,
            child: CustomPaint(
              painter: _HeartRateRingPainter(
                progress: progress,
                accentColor: accentColor,
                trackColor: theme.colorScheme.outlineVariant
                    .withValues(alpha: isDark ? 0.35 : 0.55),
                isDark: isDark,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${reading.heartRateBpm}',
                      style: AppTypography.numeric(
                        TextStyle(
                          fontSize: 52,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.5,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'BPM',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: accentColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isStreaming
                          ? DateTimeUtils.formatTimeWithSeconds(
                              reading.timestamp,
                            )
                          : 'Paused',
                      style: AppTypography.numeric(
                        (theme.textTheme.labelSmall ??
                                const TextStyle(fontSize: 11))
                            .copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          HeartRateSparkline(
            readings: recentReadings,
            lineColor: accentColor,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Physiological input only — elevated heart rate alone never proves a panic episode.',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeartRateRingPainter extends CustomPainter {
  _HeartRateRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.isDark,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 6);
    final radius = math.min(size.width, size.height) / 2 - 12;
    const startAngle = 135 * math.pi / 180;
    const totalSweep = 270 * math.pi / 180;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      totalSweep,
      false,
      trackPaint,
    );

    final activeSweep = totalSweep * progress;
    final glowPaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.30 : 0.18)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      glowPaint,
    );

    final activePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );

    final tipAngle = startAngle + activeSweep;
    final tipOffset = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tipOffset,
      6,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawCircle(tipOffset, 4, Paint()..color = accentColor);
  }

  @override
  bool shouldRepaint(covariant _HeartRateRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isDark != isDark;
  }
}

class _PanicDetectionStrip extends StatelessWidget {
  const _PanicDetectionStrip({
    required this.scenario,
    required this.reading,
    required this.latestDetectionSummary,
    required this.latestDetectionTime,
  });

  final WearableSimulationScenario scenario;
  final BiometricReading reading;
  final String? latestDetectionSummary;
  final DateTime? latestDetectionTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (
      String title,
      String subtitle,
      String badgeLabel,
      Color color,
      IconData icon,
    ) = switch (scenario) {
      WearableSimulationScenario.resting => (
        'No Panic Pattern Detected',
        'Calm resting baseline. No automatic alert active.',
        'Normal',
        StatusColorUtils.success(theme.brightness),
        Icons.verified_outlined,
      ),
      WearableSimulationScenario.elevatedNonPanic => (
        'Elevated Heart Rate Only (No Panic Alert)',
        'HR is ${reading.heartRateBpm} BPM. Elevated heart rate alone does not trigger a panic alert.',
        'Elevated HR',
        isDark ? AppColors.warningDark : AppColors.stressHigh,
        Icons.trending_up_rounded,
      ),
      WearableSimulationScenario.panicPattern => (
        'Simulated Possible Panic Episode Detected',
        latestDetectionTime != null
            ? '$latestDetectionSummary at ${DateTimeUtils.formatTimeWithSeconds(latestDetectionTime!)}. Automatic alert created.'
            : 'Simulated panic-episode pattern active.',
        'Simulated Event',
        StatusColorUtils.critical(theme.brightness),
        Icons.warning_amber_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.16),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Detection State',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    StatusBadge(label: badgeLabel, color: color),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadinessSummaryStrip extends StatelessWidget {
  const _ReadinessSummaryStrip({
    required this.latestAlert,
    required this.activeAlertCount,
    required this.autoContactCount,
    required this.sosContactCount,
  });

  final StressAlert? latestAlert;
  final int activeAlertCount;
  final int autoContactCount;
  final int sosContactCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF121C22)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _InlineStat(
                  label: 'Active Alerts',
                  value: '$activeAlertCount',
                  color: activeAlertCount > 0
                      ? StatusColorUtils.critical(theme.brightness)
                      : null,
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: theme.colorScheme.outlineVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: _InlineStat(
                    label: 'Auto Contacts',
                    value: '$autoContactCount',
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: theme.colorScheme.outlineVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: _InlineStat(
                    label: 'SOS Contacts',
                    value: '$sosContactCount',
                  ),
                ),
              ),
            ],
          ),
          if (latestAlert != null) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Latest: ${latestAlert!.triggerSource.label} • ${DateTimeUtils.formatTimeWithSeconds(latestAlert!.createdAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(
                  label: latestAlert!.status.label,
                  color: StatusColorUtils.forAlertStatus(
                    latestAlert!.status,
                    theme,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTypography.numeric(
            (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18))
                .copyWith(
              fontWeight: FontWeight.w700,
              color: color ?? theme.colorScheme.onSurface,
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

class _SimulationControlPanel extends StatelessWidget {
  const _SimulationControlPanel({
    required this.scenario,
    required this.onSelectScenario,
    required this.onTriggerPanic,
  });

  final WearableSimulationScenario scenario;
  final ValueChanged<WearableSimulationScenario> onSelectScenario;
  final VoidCallback onTriggerPanic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF10181D)
            : theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Simulation Controls',
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Resting Baseline'),
                selected: scenario == WearableSimulationScenario.resting,
                onSelected: (_) =>
                    onSelectScenario(WearableSimulationScenario.resting),
              ),
              ChoiceChip(
                label: const Text('Elevated HR (Non-Panic)'),
                selected:
                    scenario == WearableSimulationScenario.elevatedNonPanic,
                onSelected: (_) => onSelectScenario(
                  WearableSimulationScenario.elevatedNonPanic,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            scenario.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onTriggerPanic,
              icon: const Icon(Icons.notification_important_outlined),
              label: const Text('Trigger Simulated Panic Detection'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveAlertBanner extends StatelessWidget {
  const _ActiveAlertBanner({required this.activeAlertCount});

  final int activeAlertCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final critical = StatusColorUtils.critical(theme.brightness);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: critical.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: critical.withValues(alpha: 0.38)),
      ),
      child: Row(
        children: [
          Icon(Icons.campaign_outlined, color: critical, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$activeAlertCount active simulated alert(s) in this session.',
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
