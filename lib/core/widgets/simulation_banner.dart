import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Reusable banner clearly identifying simulated sensor data and in-app-only
/// alert notifications during Phase 2.
class SimulationBanner extends StatelessWidget {
  const SimulationBanner({
    super.key,
    this.title = 'Simulated Mode Active',
    this.message =
        'Sensor readings, detection events, and notifications are simulated inside this app only. No real emergency contacts are notified.',
    this.compact = false,
  });

  final String title;
  final String message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark
        ? AppColors.simulationBannerBgDark
        : AppColors.simulationBannerBgLight;
    final border = isDark
        ? AppColors.simulationBannerBorderDark
        : AppColors.simulationBannerBorderLight;
    final foreground = isDark
        ? AppColors.simulationBannerFgDark
        : AppColors.simulationBannerFgLight;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.science_outlined,
            size: 20,
            color: foreground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
