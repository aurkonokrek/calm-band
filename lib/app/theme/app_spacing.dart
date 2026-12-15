import 'package:material_ui/material_ui.dart';

/// Standardized clinical spacing, radius, and responsive layout tokens.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double cardRadius = 12;
  static const double controlRadius = 10;
  static const double pillRadius = 999;

  /// Maximum content width for centered responsive layouts on tablet and web.
  static const double maxContentWidth = 720;

  static const EdgeInsets screenPadding = EdgeInsets.all(lg);
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
}
