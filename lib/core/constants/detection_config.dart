/// Transport mechanism used to communicate with the ESP32 wearable.
///
/// Kept abstract because BLE vs. Wi-Fi connectivity is not yet finalized.
enum WearableTransportType {
  simulated(label: 'Simulated Hardware'),
  blePending(label: 'BLE (Future)'),
  wifiPending(label: 'Wi-Fi (Future)'),
  unknown(label: 'Unspecified');

  const WearableTransportType({required this.label});

  final String label;
}

/// Abstract alert notification delivery channel.
///
/// Phase 2 only simulates notifications inside the app; remote push/SMS
/// delivery is reserved for a future integration phase.
enum AlertDeliveryChannel {
  simulatedInApp(label: 'Simulated In-App Only'),
  pushPending(label: 'Remote Push (Future)'),
  smsPending(label: 'SMS Fallback (Future)');

  const AlertDeliveryChannel({required this.label});

  final String label;
}

/// Configurable system parameters for unconfirmed hardware, detection, and
/// alert delivery behavior.
///
/// Reference heart-rate bounds are intended solely for display context and
/// simulation configuration—never as standalone medical diagnostic rules.
class DetectionConfig {
  const DetectionConfig({
    this.transportType = WearableTransportType.simulated,
    this.deliveryChannel = AlertDeliveryChannel.simulatedInApp,
    this.samplingInterval = const Duration(seconds: 1),
    this.alertCooldownDuration = const Duration(seconds: 45),
    this.sosHoldDuration = const Duration(milliseconds: 1500),
    this.restingHeartRateMinBpm = 55,
    this.elevatedHeartRateThresholdBpm = 110,
    this.supportsHrv = false,
    this.supportsGsr = false,
    this.supportsSkinTemp = false,
  });

  /// Active wearable transport abstraction.
  final WearableTransportType transportType;

  /// Active alert delivery abstraction.
  final AlertDeliveryChannel deliveryChannel;

  /// Interval between simulated or future telemetry samples.
  final Duration samplingInterval;

  /// Minimum cooldown between automatic detection alerts to avoid duplicates.
  final Duration alertCooldownDuration;

  /// Press-and-hold duration required to trigger manual SOS.
  final Duration sosHoldDuration;

  /// Reference lower resting BPM bound for UI display context.
  final int restingHeartRateMinBpm;

  /// Reference elevated BPM threshold for UI display context only.
  final int elevatedHeartRateThresholdBpm;

  /// Optional secondary sensor capability flags for future ESP32 revisions.
  final bool supportsHrv;
  final bool supportsGsr;
  final bool supportsSkinTemp;

  /// Whether the system is running in Phase 2 simulated mode.
  bool get isSimulatedMode =>
      transportType == WearableTransportType.simulated ||
      deliveryChannel == AlertDeliveryChannel.simulatedInApp;
}
