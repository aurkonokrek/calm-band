import 'package:material_ui/material_ui.dart';

/// Centralized clinical color tokens for the Wearable Panic Detection & Alert System.
///
/// Both Wearer and Emergency Contact workspaces share this single clinical
/// palette. Physiological heart-rate indicators remain visually distinct from
/// possible panic indicators, automatic alerts, and manual SOS actions.
abstract final class AppColors {
  // Unified primary clinical brand color (calm clinical teal).
  static const Color seed = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFF0F766E);
  static const Color primaryDark = Color(0xFF2DD4BF);

  // Secondary clinical slate-blue accent.
  static const Color secondaryLight = Color(0xFF1D4ED8);
  static const Color secondaryDark = Color(0xFF60A5FA);

  // Clinical surfaces & borders.
  static const Color scaffoldLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFF1F5F9);
  static const Color borderLight = Color(0xFFE2E8F0);

  static const Color scaffoldDark = Color(0xFF0B1215);
  static const Color surfaceDark = Color(0xFF131D22);
  static const Color surfaceVariantDark = Color(0xFF1B282E);
  static const Color borderDark = Color(0xFF283840);

  // Physiological heart-rate & arousal indicator colors (non-diagnostic).
  static const Color stressLow = Color(0xFF15803D);
  static const Color stressModerate = Color(0xFFD97706);
  static const Color stressHigh = Color(0xFFEA580C);
  static const Color stressVeryHigh = Color(0xFFB45309);

  // Possible panic-episode indicator & automatic alert accent.
  static const Color possiblePanicIndicator = Color(0xFFC2410C);
  static const Color automaticAlertAccent = Color(0xFFB91C1C);

  // Manual SOS colors (explicit emergency action).
  static const Color sosCritical = Color(0xFFDC2626);
  static const Color sosCriticalContainer = Color(0xFFFEE2E2);

  // Semantic role & status accents (preserved for compatibility).
  static const Color wearerAccent = Color(0xFF0F766E);
  static const Color contactAccent = Color(0xFF1D4ED8);

  // Dark-mode readable semantic variants.
  static const Color successDark = Color(0xFF4ADE80);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color criticalDark = Color(0xFFF87171);
  static const Color infoDark = Color(0xFF60A5FA);

  // Simulation mode banner tokens.
  static const Color simulationBannerBgLight = Color(0xFFFEF3C7);
  static const Color simulationBannerBorderLight = Color(0xFFF59E0B);
  static const Color simulationBannerFgLight = Color(0xFF78350F);

  static const Color simulationBannerBgDark = Color(0xFF451A03);
  static const Color simulationBannerBorderDark = Color(0xFFD97706);
  static const Color simulationBannerFgDark = Color(0xFFFDE68A);
}
