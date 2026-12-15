import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Compact semantic pill badge for connection, arousal, or alert statuses.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  Color _resolveForegroundColor(ThemeData theme) {
    if (theme.brightness != Brightness.dark) {
      return color;
    }
    final hsl = HSLColor.fromColor(color);
    // Ensure dark-mode foreground text, icon, and border have strong contrast
    // against dark tinted pill backgrounds without altering already-light tokens.
    if (hsl.lightness >= 0.70) {
      return color;
    }
    return hsl
        .withLightness(0.74)
        .withSaturation(math.min(hsl.saturation, 0.85))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground = _resolveForegroundColor(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: foreground.withValues(alpha: isDark ? 0.45 : 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
