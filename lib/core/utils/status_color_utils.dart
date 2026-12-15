import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../domain/entities/biometric_reading.dart';
import '../../domain/entities/stress_alert.dart';

/// Shared semantic color mappings for physiological levels, alert statuses,
/// and device connection states across light and dark clinical themes.
abstract final class StatusColorUtils {
  static Color success(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.successDark : AppColors.stressLow;

  static Color warning(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.warningDark
          : AppColors.stressModerate;

  static Color critical(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.criticalDark
          : AppColors.sosCritical;

  static Color info(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.infoDark : AppColors.contactAccent;

  static Color neutral(ThemeData theme) => theme.colorScheme.outline;

  static Color forStressLevel(
    PhysiologicalStressLevel level, {
    Brightness brightness = Brightness.light,
  }) {
    if (brightness == Brightness.dark) {
      return switch (level) {
        PhysiologicalStressLevel.low => AppColors.successDark,
        PhysiologicalStressLevel.moderate => AppColors.warningDark,
        PhysiologicalStressLevel.elevated => const Color(0xFFFB923C),
        PhysiologicalStressLevel.high => AppColors.criticalDark,
      };
    }
    return switch (level) {
      PhysiologicalStressLevel.low => AppColors.stressLow,
      PhysiologicalStressLevel.moderate => AppColors.stressModerate,
      PhysiologicalStressLevel.elevated => AppColors.stressHigh,
      PhysiologicalStressLevel.high => AppColors.possiblePanicIndicator,
    };
  }

  static Color forAlertStatus(AlertStatus status, ThemeData theme) {
    return switch (status) {
      AlertStatus.dispatched => critical(theme.brightness),
      AlertStatus.acknowledgedByContact => info(theme.brightness),
      AlertStatus.resolved => success(theme.brightness),
      AlertStatus.pendingConfirmation => warning(theme.brightness),
      AlertStatus.cancelledByWearer => neutral(theme),
    };
  }
}
