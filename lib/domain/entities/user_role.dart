/// Supported user roles in the Panic Detection and Alert System.
enum UserRole {
  wearer(
    label: 'Wearer',
    subtitle:
        'Monitor ESP32 heart-rate telemetry, possible panic indicators, and manual SOS.',
  ),
  emergencyContact(
    label: 'Emergency Contact',
    subtitle:
        'View and acknowledge incoming panic-detection or manual SOS alerts.',
  );

  const UserRole({
    required this.label,
    required this.subtitle,
  });

  /// Display title for role selection and workspace headers.
  final String label;

  /// Short summary describing the role's responsibilities.
  final String subtitle;
}
