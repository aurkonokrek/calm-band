import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/status_color_utils.dart';

/// Prominent, warm-urgency Manual Emergency SOS bar requiring a sustained
/// press-and-hold gesture to prevent accidental activation.
class ManualSosButton extends StatefulWidget {
  const ManualSosButton({
    super.key,
    required this.holdDuration,
    required this.onSosTriggered,
  });

  final Duration holdDuration;
  final VoidCallback onSosTriggered;

  @override
  State<ManualSosButton> createState() => _ManualSosButtonState();
}

class _ManualSosButtonState extends State<ManualSosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _triggeredDuringPress = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_triggeredDuringPress) {
          _triggeredDuringPress = true;
          widget.onSosTriggered();
          _controller.reset();
        }
      });
  }

  @override
  void didUpdateWidget(covariant ManualSosButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdDuration != widget.holdDuration) {
      _controller.duration = widget.holdDuration;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startHold() {
    _triggeredDuringPress = false;
    _controller.forward(from: 0);
  }

  void _cancelHold() {
    if (!_triggeredDuringPress && _controller.isAnimating) {
      _controller.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final criticalColor = StatusColorUtils.critical(theme.brightness);
    final holdSeconds = (widget.holdDuration.inMilliseconds / 1000)
        .toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF2D1216),
                  const Color(0xFF1A1014),
                ]
              : [
                  const Color(0xFFFFF1F2),
                  const Color(0xFFFFE4E6),
                ],
        ),
        border: Border.all(
          color: criticalColor.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: criticalColor.withValues(alpha: 0.16),
                ),
                child: Icon(
                  Icons.sos_rounded,
                  color: criticalColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manual Emergency SOS',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: criticalColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Hold ${holdSeconds}s to alert SOS contacts • Simulated in-app',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progress = _controller.value;
              final percent = (progress * 100).round();
              return Semantics(
                button: true,
                label: 'Press and hold for Manual SOS',
                child: GestureDetector(
                  onTapDown: (_) => _startHold(),
                  onTapUp: (_) => _cancelHold(),
                  onTapCancel: _cancelHold,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.sosCritical,
                          Color(0xFFE11D48),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.sosCritical.withValues(
                            alpha: isDark ? 0.35 : 0.22,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            heightFactor: 1,
                            child: Container(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.touch_app_outlined,
                              color: Colors.white,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                progress > 0
                                    ? 'Keep Holding... $percent%'
                                    : 'Hold for Simulated SOS',
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Independent from automatic panic detection. Brief taps are ignored.',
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
