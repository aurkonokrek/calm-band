/// Lightweight date/time formatting helpers avoiding heavy localization setup.
abstract final class DateTimeUtils {
  /// Formats [dateTime] as `HH:mm:ss` in local time.
  static String formatTimeWithSeconds(DateTime dateTime) {
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    final s = local.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Formats [dateTime] as `HH:mm` in local time.
  static String formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Formats [dateTime] as `YYYY-MM-DD HH:mm`.
  static String formatDateAndTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final mo = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$mo-$d ${formatTime(local)}';
  }
}
