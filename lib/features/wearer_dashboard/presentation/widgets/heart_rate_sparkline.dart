import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../domain/entities/biometric_reading.dart';

/// Futuristic wearable heart-rate waveform with luminous gradient fill,
/// subtle reference lines, live endpoint halo, and tabular Min/Avg/Max stats.
class HeartRateSparkline extends StatelessWidget {
  const HeartRateSparkline({
    super.key,
    required this.readings,
    required this.lineColor,
  });

  final List<BiometricReading> readings;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (readings.isEmpty) {
      return const SizedBox(height: 112);
    }

    final values = readings.map((r) => r.heartRateBpm).toList();
    final minBpm = values.reduce(math.min);
    final maxBpm = values.reduce(math.max);
    final avgBpm = (values.reduce((a, b) => a + b) / values.length).round();
    final startLabel = DateTimeUtils.formatTimeWithSeconds(
      readings.first.timestamp,
    );
    final endLabel = DateTimeUtils.formatTimeWithSeconds(
      readings.last.timestamp,
    );
    final timeRangeLabel = startLabel == endLabel
        ? '$startLabel (${values.length} sim)'
        : '$startLabel–$endLabel (${values.length} sim)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 104,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                lineColor.withValues(alpha: isDark ? 0.08 : 0.05),
                Colors.transparent,
              ],
            ),
          ),
          child: CustomPaint(
            painter: _WaveformPainter(
              values: values,
              lineColor: lineColor,
              gridColor: theme.colorScheme.outlineVariant,
              surfaceColor: theme.colorScheme.surface,
              isDark: isDark,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            _MetricChip(label: 'Min', value: '$minBpm'),
            _MetricChip(label: 'Avg', value: '$avgBpm'),
            _MetricChip(label: 'Max', value: '$maxBpm'),
            Text(
              timeRangeLabel,
              style: AppTypography.numeric(
                (theme.textTheme.labelSmall ?? const TextStyle(fontSize: 11))
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RichText(
      text: TextSpan(
        style: AppTypography.numeric(
          theme.textTheme.labelSmall ?? const TextStyle(fontSize: 11),
        ),
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          TextSpan(
            text: '$value BPM',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
    required this.surfaceColor,
    required this.isDark,
  });

  final List<int> values;
  final Color lineColor;
  final Color gridColor;
  final Color surfaceColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: isDark ? 0.3 : 0.45)
      ..strokeWidth = 0.8;

    for (final fraction in const [0.2, 0.5, 0.8]) {
      final y = size.height * fraction;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.length == 1) {
      final center = Offset(size.width / 2, size.height / 2);
      canvas.drawCircle(center, 5, Paint()..color = lineColor);
      return;
    }

    final minVal = values.reduce(math.min).toDouble();
    final maxVal = values.reduce(math.max).toDouble();
    final span = math.max(maxVal - minVal, 10.0);
    const verticalPad = 10.0;
    final usableHeight = math.max(size.height - verticalPad * 2, 1.0);

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * (size.width - 10) + 5;
      final normalized = (values[i] - minVal) / span;
      final y = size.height - verticalPad - (normalized * usableHeight);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: isDark ? 0.30 : 0.20),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final glowPaint = Paint()
      ..color = lineColor.withValues(alpha: isDark ? 0.28 : 0.16)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawPath(linePath, glowPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, linePaint);

    final latest = points.last;
    canvas.drawCircle(
      latest,
      8,
      Paint()..color = lineColor.withValues(alpha: 0.24),
    );
    canvas.drawCircle(latest, 4.5, Paint()..color = surfaceColor);
    canvas.drawCircle(latest, 3.2, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.isDark != isDark;
  }
}
