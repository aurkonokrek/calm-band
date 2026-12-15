import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/responsive_content_container.dart';

/// Futuristic wearable-wellness onboarding introducing biometric monitoring,
/// alert pathways, and the local simulated prototype scope.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      icon: Icons.monitor_heart_outlined,
      stepNumber: '01 / 03',
      tag: 'Biometric Context',
      title: 'ESP32 Heart-Rate & Panic Monitoring',
      description:
          'Tracks heart-rate readings from an ESP32 wearable and highlights possible panic-episode indicators. High heart rate alone is never treated as proof of a panic attack or a medical diagnosis.',
    ),
    _OnboardingSlide(
      icon: Icons.notifications_active_outlined,
      stepNumber: '02 / 03',
      tag: 'Alert Pathways',
      title: 'Automatic Alerts & Manual SOS',
      description:
          'When a simulated panic detection event occurs, an alert is automatically created for registered emergency contacts. A separate press-and-hold Manual SOS remains available anytime.',
    ),
    _OnboardingSlide(
      icon: Icons.science_outlined,
      stepNumber: '03 / 03',
      tag: 'Simulated Scope',
      title: 'In-App Simulated Prototype Mode',
      description:
          'In this stage, all sensor readings, panic detections, and alert notifications are simulated inside this app only—no real push notifications or messages are sent to external devices.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToRoleSelection() {
    Navigator.of(context).pushReplacementNamed(RouteNames.roleSelection);
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToRoleSelection();
    }
  }

  Color _accentForIndex(int index, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (index) {
      0 => isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488),
      1 => isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
      _ => isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isLastPage = _currentPage == _slides.length - 1;
    final activeAccent = _accentForIndex(_currentPage, theme.brightness);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.55),
                  radius: 1.05,
                  colors: [
                    activeAccent.withValues(alpha: isDark ? 0.18 : 0.12),
                    theme.colorScheme.surface,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ResponsiveContentContainer(
              maxWidth: 560,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activeAccent.withValues(alpha: 0.14),
                          ),
                          child: Icon(
                            Icons.sensors_rounded,
                            size: 18,
                            color: activeAccent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Panic Detection & Alert',
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _goToRoleSelection,
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        itemBuilder: (context, index) {
                          final slide = _slides[index];
                          final accent = _accentForIndex(
                            index,
                            theme.brightness,
                          );
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(height: AppSpacing.md),
                                      _OnboardingHeroOrb(
                                        icon: slide.icon,
                                        accent: accent,
                                        slideIndex: index,
                                        isDark: isDark,
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: AppSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.pillRadius,
                                          ),
                                          border: Border.all(
                                            color: accent.withValues(
                                              alpha: 0.28,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          '${slide.stepNumber} • ${slide.tag}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        slide.title,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 440,
                                        ),
                                        child: Text(
                                          slide.description,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            height: 1.55,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _slides.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          height: 6,
                          width: index == _currentPage ? 28 : 8,
                          decoration: BoxDecoration(
                            color: index == _currentPage
                                ? activeAccent
                                : theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.pillRadius,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: activeAccent,
                          foregroundColor: isDark
                              ? const Color(0xFF071014)
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.pillRadius,
                            ),
                          ),
                        ),
                        onPressed: _nextPage,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLastPage ? 'Get Started' : 'Continue',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFF071014)
                                    : Colors.white,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              isLastPage
                                  ? Icons.arrow_forward_rounded
                                  : Icons.chevron_right_rounded,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingHeroOrb extends StatelessWidget {
  const _OnboardingHeroOrb({
    required this.icon,
    required this.accent,
    required this.slideIndex,
    required this.isDark,
  });

  final IconData icon;
  final Color accent;
  final int slideIndex;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 152,
      height: 152,
      child: CustomPaint(
        painter: _HeroOrbPainter(
          accent: accent,
          slideIndex: slideIndex,
          isDark: isDark,
        ),
        child: Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: isDark ? 0.28 : 0.18),
                  accent.withValues(alpha: isDark ? 0.10 : 0.06),
                ],
              ),
              border: Border.all(
                color: accent.withValues(alpha: 0.4),
                width: 1.2,
              ),
            ),
            child: Icon(icon, size: 32, color: accent),
          ),
        ),
      ),
    );
  }
}

class _HeroOrbPainter extends CustomPainter {
  _HeroOrbPainter({
    required this.accent,
    required this.slideIndex,
    required this.isDark,
  });

  final Color accent;
  final int slideIndex;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 8;
    final midRadius = outerRadius - 14;

    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.14 : 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    canvas.drawCircle(
      center,
      midRadius,
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.22 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final startAngle = (-90 + slideIndex * 45) * math.pi / 180;
    const sweep = 210 * math.pi / 180;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      startAngle,
      sweep,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroOrbPainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.slideIndex != slideIndex ||
        oldDelegate.isDark != isDark;
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.stepNumber,
    required this.tag,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String stepNumber;
  final String tag;
  final String title;
  final String description;
}
