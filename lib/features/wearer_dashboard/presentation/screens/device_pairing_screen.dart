import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/wearable_status.dart';

enum _PairingStep {
  intro,
  scanning,
  discovered,
  pairing,
  success,
  failure,
}

class _SimulatedDeviceCandidate {
  const _SimulatedDeviceCandidate({
    required this.id,
    required this.name,
    required this.description,
    this.shouldFail = false,
  });

  final String id;
  final String name;
  final String description;
  final bool shouldFail;
}

/// Direction C simulated ESP32 device-pairing experience with radial ambient
/// atmosphere, custom-painted orbital scanning/pairing states, and clear
/// protocol-agnostic simulation labeling.
class DevicePairingScreen extends ConsumerStatefulWidget {
  const DevicePairingScreen({super.key});

  @override
  ConsumerState<DevicePairingScreen> createState() =>
      _DevicePairingScreenState();
}

class _DevicePairingScreenState extends ConsumerState<DevicePairingScreen> {
  static const List<_SimulatedDeviceCandidate> _candidates = [
    _SimulatedDeviceCandidate(
      id: 'SIM-ESP32-01',
      name: 'ESP32 PanicMonitor (Simulated)',
      description: 'Simulated heart-rate wearable • Protocol unconfirmed',
    ),
    _SimulatedDeviceCandidate(
      id: 'SIM-ESP32-S3-02',
      name: 'ESP32-S3 Wellness Band (Simulated)',
      description: 'Simulated secondary prototype unit • Protocol unconfirmed',
    ),
    _SimulatedDeviceCandidate(
      id: 'SIM-FAIL-99',
      name: 'Unresponsive Test Unit (Simulate Error)',
      description: 'Use to test connection failure & troubleshooting flow',
      shouldFail: true,
    ),
  ];

  _PairingStep _step = _PairingStep.intro;
  _SimulatedDeviceCandidate? _selectedCandidate;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startScan() {
    _timer?.cancel();
    setState(() {
      _step = _PairingStep.scanning;
      _selectedCandidate = null;
    });
    _timer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() => _step = _PairingStep.discovered);
    });
  }

  void _pairCandidate(_SimulatedDeviceCandidate candidate) {
    _timer?.cancel();
    setState(() {
      _selectedCandidate = candidate;
      _step = _PairingStep.pairing;
    });
    _timer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      if (candidate.shouldFail) {
        setState(() => _step = _PairingStep.failure);
      } else {
        ref.read(wearableStateProvider.notifier).pairSimulatedDevice(
              deviceName: candidate.name,
              deviceId: candidate.id,
            );
        setState(() => _step = _PairingStep.success);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wearable = ref.watch(wearableStateProvider);
    final status = wearable.status;
    final defaultAccent =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
    final stageAccent = switch (_step) {
      _PairingStep.success => StatusColorUtils.success(theme.brightness),
      _PairingStep.failure => StatusColorUtils.critical(theme.brightness),
      _ => defaultAccent,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect Your Wearable'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.55),
                  radius: 1.05,
                  colors: [
                    stageAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                    theme.colorScheme.surface,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: ResponsiveContentContainer(
              child: ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  _CurrentConnectionStrip(
                    status: status,
                    onDisconnect: status.connectionState !=
                            WearableConnectionState.disconnected
                        ? () {
                            ref
                                .read(wearableStateProvider.notifier)
                                .disconnectDevice();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Simulated wearable disconnected.'),
                              ),
                            );
                          }
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  switch (_step) {
                    _PairingStep.intro => _IntroView(
                        accent: stageAccent,
                        isDark: isDark,
                        onStartScan: _startScan,
                      ),
                    _PairingStep.scanning => _ProgressView(
                        accent: stageAccent,
                        isDark: isDark,
                        title: 'Searching for Simulated Devices...',
                        subtitle:
                            'Scanning for prototype ESP32 wearables without assuming BLE or Wi-Fi.',
                      ),
                    _PairingStep.discovered => _DiscoveredListView(
                        candidates: _candidates,
                        accent: stageAccent,
                        isDark: isDark,
                        onSelect: _pairCandidate,
                        onRescan: _startScan,
                      ),
                    _PairingStep.pairing => _ProgressView(
                        accent: stageAccent,
                        isDark: isDark,
                        title:
                            'Pairing ${_selectedCandidate?.name ?? "Wearable"}...',
                        subtitle: 'Establishing simulated local session link.',
                      ),
                    _PairingStep.success => _SuccessView(
                        deviceName:
                            _selectedCandidate?.name ?? status.deviceName,
                        deviceId:
                            _selectedCandidate?.id ?? status.deviceId ?? 'SIM',
                        accent: stageAccent,
                        isDark: isDark,
                        onManage: () => Navigator.of(context)
                            .pushReplacementNamed(RouteNames.deviceManagement),
                        onDone: () => Navigator.of(context).pop(),
                      ),
                    _PairingStep.failure => _FailureView(
                        deviceName:
                            _selectedCandidate?.name ?? 'Selected Device',
                        errorColor: stageAccent,
                        isDark: isDark,
                        onRetry: _startScan,
                      ),
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentConnectionStrip extends StatelessWidget {
  const _CurrentConnectionStrip({
    required this.status,
    required this.onDisconnect,
  });

  final WearableStatus status;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isConnected =
        status.connectionState != WearableConnectionState.disconnected;
    final badgeColor = isConnected
        ? StatusColorUtils.success(theme.brightness)
        : StatusColorUtils.neutral(theme);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF121C22)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isConnected ? status.deviceName : 'No device connected',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 2),
              StatusBadge(
                label: status.connectionState.label,
                color: badgeColor,
              ),
            ],
          ),
          if (onDisconnect != null)
            TextButton(
              onPressed: onDisconnect,
              child: const Text('Disconnect'),
            ),
        ],
      ),
    );
  }
}

class _PairingOrbitGraphic extends StatelessWidget {
  const _PairingOrbitGraphic({
    required this.icon,
    required this.accent,
    required this.isDark,
    this.sweepDegrees = 220,
    this.showSpinner = false,
  });

  final IconData icon;
  final Color accent;
  final bool isDark;
  final double sweepDegrees;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      height: 136,
      child: CustomPaint(
        painter: _OrbitGraphicPainter(
          accent: accent,
          isDark: isDark,
          sweepDegrees: sweepDegrees,
        ),
        child: Center(
          child: showSpinner
              ? SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: accent,
                  ),
                )
              : Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: isDark ? 0.20 : 0.14),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(icon, size: 30, color: accent),
                ),
        ),
      ),
    );
  }
}

class _OrbitGraphicPainter extends CustomPainter {
  _OrbitGraphicPainter({
    required this.accent,
    required this.isDark,
    required this.sweepDegrees,
  });

  final Color accent;
  final bool isDark;
  final double sweepDegrees;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2 - 8;
    final inner = outer - 14;

    canvas.drawCircle(
      center,
      outer,
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.14 : 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      center,
      inner,
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.22 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outer),
      -90 * math.pi / 180,
      sweepDegrees * math.pi / 180,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitGraphicPainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.sweepDegrees != sweepDegrees ||
        oldDelegate.isDark != isDark;
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({
    required this.accent,
    required this.isDark,
    required this.onStartScan,
  });

  final Color accent;
  final bool isDark;
  final VoidCallback onStartScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  accent.withValues(alpha: 0.14),
                  const Color(0xFF0F181D),
                ]
              : [
                  accent.withValues(alpha: 0.08),
                  Colors.white,
                ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.25 : 0.18),
        ),
      ),
      child: Column(
        children: [
          _PairingOrbitGraphic(
            icon: Icons.watch_outlined,
            accent: accent,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Connect Your Wearable',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Simulated pairing mode (no real hardware). Previews ESP32 discovery and connection without assuming BLE or Wi-Fi.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
              ),
              onPressed: onStartScan,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Start Simulated Scan'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressView extends StatelessWidget {
  const _ProgressView({
    required this.accent,
    required this.isDark,
    required this.title,
    required this.subtitle,
  });

  final Color accent;
  final bool isDark;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: isDark
            ? const Color(0xFF10191F)
            : theme.colorScheme.surfaceContainerLow,
        border: Border.all(
          color: accent.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        children: [
          _PairingOrbitGraphic(
            icon: Icons.sensors_rounded,
            accent: accent,
            isDark: isDark,
            sweepDegrees: 150,
            showSpinner: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveredListView extends StatelessWidget {
  const _DiscoveredListView({
    required this.candidates,
    required this.accent,
    required this.isDark,
    required this.onSelect,
    required this.onRescan,
  });

  final List<_SimulatedDeviceCandidate> candidates;
  final Color accent;
  final bool isDark;
  final ValueChanged<_SimulatedDeviceCandidate> onSelect;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Discovered Simulated Devices',
              style: theme.textTheme.titleMedium,
            ),
            TextButton.icon(
              onPressed: onRescan,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Rescan'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ...candidates.map((candidate) {
          final itemColor = candidate.shouldFail
              ? StatusColorUtils.critical(theme.brightness)
              : accent;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF111A20)
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: itemColor.withValues(alpha: 0.30),
                  ),
                ),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: itemColor.withValues(alpha: 0.14),
                    ),
                    child: Icon(
                      candidate.shouldFail
                          ? Icons.error_outline_rounded
                          : Icons.watch_outlined,
                      color: itemColor,
                    ),
                  ),
                  title: Text(candidate.name),
                  subtitle: Text('${candidate.id} • ${candidate.description}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => onSelect(candidate),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({
    required this.deviceName,
    required this.deviceId,
    required this.accent,
    required this.isDark,
    required this.onManage,
    required this.onDone,
  });

  final String deviceName;
  final String deviceId;
  final Color accent;
  final bool isDark;
  final VoidCallback onManage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  accent.withValues(alpha: 0.16),
                  const Color(0xFF0F181D),
                ]
              : [
                  accent.withValues(alpha: 0.10),
                  Colors.white,
                ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          _PairingOrbitGraphic(
            icon: Icons.check_rounded,
            accent: accent,
            isDark: isDark,
            sweepDegrees: 360,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Simulated Device Paired',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$deviceName ($deviceId) is now streaming simulated telemetry.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onManage,
              child: const Text('Open Device Management'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onDone,
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({
    required this.deviceName,
    required this.errorColor,
    required this.isDark,
    required this.onRetry,
  });

  final String deviceName;
  final Color errorColor;
  final bool isDark;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  errorColor.withValues(alpha: 0.16),
                  const Color(0xFF141115),
                ]
              : [
                  errorColor.withValues(alpha: 0.08),
                  Colors.white,
                ],
        ),
        border: Border.all(color: errorColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _PairingOrbitGraphic(
              icon: Icons.link_off_rounded,
              accent: errorColor,
              isDark: isDark,
              sweepDegrees: 110,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Simulated Connection Failed',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(color: errorColor),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Could not complete simulated pairing with $deviceName.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Troubleshooting:\n'
            '• Ensure the wearable is powered on and nearby.\n'
            '• Confirm no other phone is connected to the unit.\n'
            '• Retry the scan and select a responsive device.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry Scan'),
          ),
        ],
      ),
    );
  }
}
