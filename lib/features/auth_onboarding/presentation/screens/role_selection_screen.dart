import 'dart:math' as math;

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/theme_mode_toggle_button.dart';
import '../../../../domain/entities/user_role.dart';

/// Immersive orbital role-selection entry point continuing the Direction C
/// wearable-wellness visual language without conventional role cards.
class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole _highlightedRole = UserRole.wearer;

  Future<void> _enterRole(UserRole role) async {
    final userId = ref.read(authenticatedUserIdProvider);
    if (userId != null) {
      final profileAsync = ref.read(userProfileProvider);
      if (profileAsync.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loading your account permissions. Please wait.'),
          ),
        );
        return;
      }
      if (profileAsync.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to verify role permissions. Check your connection and try again.',
            ),
          ),
        );
        return;
      }
      final profile = profileAsync.valueOrNull;
      if (profile != null) {
        final allowed = role == UserRole.wearer
            ? profile.canActAsWearer
            : profile.canActAsContact;
        if (!allowed) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Your account is not authorized for the ${role.label} role.',
              ),
            ),
          );
          return;
        }
      }

      // Enforce Android notification readiness for Emergency Contacts.
      if (role == UserRole.emergencyContact) {
        final fcm = ref.read(fcmPushServiceProvider);
        if (fcm.isSupported) {
          final authStatus = await fcm.getAuthorizationStatus();
          final token = await fcm.getToken();
          final prefsEnabled = profile?.notificationsEnabled ?? false;
          final isReady =
              (authStatus == AuthorizationStatus.authorized ||
                  authStatus == AuthorizationStatus.provisional) &&
              token != null &&
              token.isNotEmpty &&
              prefsEnabled;
          if (!isReady && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Enable emergency notifications in Settings before acting as an Emergency Contact.',
                ),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: () =>
                      Navigator.of(context)
                          .pushNamed(RouteNames.contactSettings),
                ),
              ),
            );
            return;
          }
        }
      }
    }

    if (!mounted) return;
    final route = role == UserRole.wearer
        ? RouteNames.wearerHome
        : RouteNames.emergencyContactHome;
    unawaited(Navigator.of(context).pushNamed(route));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final config = ref.watch(detectionConfigProvider);

    final wearerAccent = isDark
        ? const Color(0xFF2DD4BF)
        : const Color(0xFF0D9488);
    final contactAccent = isDark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF2563EB);
    final activeAccent = _highlightedRole == UserRole.wearer
        ? wearerAccent
        : contactAccent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calm Band'),
        actions: [
          const ThemeModeToggleButton(),
          IconButton(
            tooltip: 'View Onboarding',
            onPressed: () =>
                Navigator.of(context)
                    .pushReplacementNamed(RouteNames.onboarding),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 1.05,
                  colors: [
                    activeAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                    theme.colorScheme.surface,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ResponsiveContentContainer(
              maxWidth: 680,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: config.transportType.label,
                          color: wearerAccent,
                          icon: Icons.memory_outlined,
                        ),
                        StatusBadge(
                          label: config.deliveryChannel.label,
                          color: contactAccent,
                          icon: Icons.notifications_none_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Select Prototype Role',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Tap a workspace node on the safety orbit to enter.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final userId = ref.watch(authenticatedUserIdProvider);
                        final authRepo = ref.watch(
                          supabaseAuthRepositoryProvider,
                        );
                        if (userId != null && authRepo != null) {
                          return Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            children: [
                              Text(
                                authRepo.currentUser?.email ?? 'Signed in',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => authRepo.signOut(),
                                icon: const Icon(Icons.logout, size: 16),
                                label: const Text('Sign Out'),
                              ),
                            ],
                          );
                        }
                        return TextButton.icon(
                          onPressed: () =>
                              Navigator.of(context).pushNamed(RouteNames.auth),
                          icon: const Icon(Icons.person_outline, size: 16),
                          label: const Text('Sign In / Account'),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _OrbitalRoleConstellation(
                    wearerAccent: wearerAccent,
                    contactAccent: contactAccent,
                    highlightedRole: _highlightedRole,
                    isDark: isDark,
                    onHoverRole: (role) {
                      if (_highlightedRole != role) {
                        setState(() => _highlightedRole = role);
                      }
                    },
                    onSelectRole: _enterRole,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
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
                      onPressed: () => _enterRole(_highlightedRole),
                      icon: Icon(
                        _highlightedRole == UserRole.wearer
                            ? Icons.monitor_heart_outlined
                            : Icons.shield_outlined,
                      ),
                      label: Text('Continue as ${_highlightedRole.label}'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Elevated heart rate alone is never proof of a panic attack. All alerts are simulated in-app.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitalRoleConstellation extends StatelessWidget {
  const _OrbitalRoleConstellation({
    required this.wearerAccent,
    required this.contactAccent,
    required this.highlightedRole,
    required this.isDark,
    required this.onHoverRole,
    required this.onSelectRole,
  });

  final Color wearerAccent;
  final Color contactAccent;
  final UserRole highlightedRole;
  final bool isDark;
  final ValueChanged<UserRole> onHoverRole;
  final ValueChanged<UserRole> onSelectRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeAccent = highlightedRole == UserRole.wearer
        ? wearerAccent
        : contactAccent;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460;

        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _OrbitBackdropPainter(
                  wearerAccent: wearerAccent,
                  contactAccent: contactAccent,
                  highlightedRole: highlightedRole,
                  isDark: isDark,
                  isCompact: isCompact,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Column(
                children: [
                  // Central biometric sync hub
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          activeAccent.withValues(alpha: isDark ? 0.28 : 0.18),
                          activeAccent.withValues(alpha: 0.04),
                        ],
                      ),
                      border: Border.all(
                        color: activeAccent.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    ),
                    child: Icon(
                      Icons.sensors_rounded,
                      size: 30,
                      color: activeAccent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Single-Session Safety Link',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (isCompact)
                    Column(
                      children: [
                        _OrbitalRoleNode(
                          role: UserRole.wearer,
                          tag: 'Live Telemetry & SOS',
                          icon: Icons.monitor_heart_outlined,
                          accent: wearerAccent,
                          isHighlighted: highlightedRole == UserRole.wearer,
                          isDark: isDark,
                          onHover: () => onHoverRole(UserRole.wearer),
                          onTap: () => onSelectRole(UserRole.wearer),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _OrbitalRoleNode(
                          role: UserRole.emergencyContact,
                          tag: 'Alert Response & Status',
                          icon: Icons.shield_outlined,
                          accent: contactAccent,
                          isHighlighted:
                              highlightedRole == UserRole.emergencyContact,
                          isDark: isDark,
                          onHover: () => onHoverRole(UserRole.emergencyContact),
                          onTap: () => onSelectRole(UserRole.emergencyContact),
                        ),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _OrbitalRoleNode(
                            role: UserRole.wearer,
                            tag: 'Live Telemetry & SOS',
                            icon: Icons.monitor_heart_outlined,
                            accent: wearerAccent,
                            isHighlighted: highlightedRole == UserRole.wearer,
                            isDark: isDark,
                            onHover: () => onHoverRole(UserRole.wearer),
                            onTap: () => onSelectRole(UserRole.wearer),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(
                          child: _OrbitalRoleNode(
                            role: UserRole.emergencyContact,
                            tag: 'Alert Response & Status',
                            icon: Icons.shield_outlined,
                            accent: contactAccent,
                            isHighlighted:
                                highlightedRole == UserRole.emergencyContact,
                            isDark: isDark,
                            onHover: () =>
                                onHoverRole(UserRole.emergencyContact),
                            onTap: () =>
                                onSelectRole(UserRole.emergencyContact),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OrbitalRoleNode extends StatelessWidget {
  const _OrbitalRoleNode({
    required this.role,
    required this.tag,
    required this.icon,
    required this.accent,
    required this.isHighlighted,
    required this.isDark,
    required this.onHover,
    required this.onTap,
  });

  final UserRole role;
  final String tag;
  final IconData icon;
  final Color accent;
  final bool isHighlighted;
  final bool isDark;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      onHover: (hovering) {
        if (hovering) onHover();
      },
      onFocusChange: (focused) {
        if (focused) onHover();
      },
      borderRadius: BorderRadius.circular(28),
      hoverColor: accent.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(
                      alpha: isHighlighted
                          ? (isDark ? 0.30 : 0.22)
                          : (isDark ? 0.14 : 0.10),
                    ),
                    accent.withValues(alpha: 0.03),
                  ],
                ),
                border: Border.all(
                  color: accent.withValues(alpha: isHighlighted ? 0.85 : 0.35),
                  width: isHighlighted ? 2.2 : 1.2,
                ),
                boxShadow: isHighlighted
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: isDark ? 0.28 : 0.18),
                          blurRadius: 18,
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, size: 34, color: accent),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              tag,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              role.label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                role.subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitBackdropPainter extends CustomPainter {
  _OrbitBackdropPainter({
    required this.wearerAccent,
    required this.contactAccent,
    required this.highlightedRole,
    required this.isDark,
    required this.isCompact,
  });

  final Color wearerAccent;
  final Color contactAccent;
  final UserRole highlightedRole;
  final bool isDark;
  final bool isCompact;

  @override
  void paint(Canvas canvas, Size size) {
    final hubCenter = Offset(size.width / 2, 52);
    final ringPaint = Paint()
      ..color =
          (highlightedRole == UserRole.wearer ? wearerAccent : contactAccent)
              .withValues(alpha: isDark ? 0.14 : 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(hubCenter, 54, ringPaint);
    canvas.drawCircle(hubCenter, 82, ringPaint);

    if (!isCompact) {
      final leftTarget = Offset(size.width * 0.25, 178);
      final rightTarget = Offset(size.width * 0.75, 178);

      _drawSignalArc(
        canvas,
        hubCenter,
        leftTarget,
        wearerAccent.withValues(
          alpha: highlightedRole == UserRole.wearer ? 0.55 : 0.22,
        ),
        -24,
      );
      _drawSignalArc(
        canvas,
        hubCenter,
        rightTarget,
        contactAccent.withValues(
          alpha: highlightedRole == UserRole.emergencyContact ? 0.55 : 0.22,
        ),
        24,
      );
    } else {
      final linePaint = Paint()
        ..color =
            (highlightedRole == UserRole.wearer ? wearerAccent : contactAccent)
                .withValues(alpha: 0.22)
        ..strokeWidth = 1.4;
      canvas.drawLine(
        Offset(size.width / 2, 92),
        Offset(size.width / 2, size.height - 40),
        linePaint,
      );
    }
  }

  void _drawSignalArc(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double curveOffset,
  ) {
    final mid = Offset(
      (start.dx + end.dx) / 2 + curveOffset,
      math.min(start.dy, end.dy) + 12,
    );
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitBackdropPainter oldDelegate) {
    return oldDelegate.highlightedRole != highlightedRole ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isCompact != isCompact;
  }
}
