# Calm Band — Known Limitations

## External integrations
1. **Supabase credentials and deployment status are environment-specific.** The app supports Supabase Auth and repositories, but live operation requires valid `--dart-define` values and migrations applied to the target project.
2. **FCM delivery is externally configured.** The Android client, token repository, Edge Function, and notification handling are implemented, but delivery requires matching Firebase registration, Edge Function secrets, and two-device testing.
3. **Windows WNS support is optional and not equivalent to Android FCM verification.** Remote WNS delivery requires packaged Windows configuration and credentials.
4. **Hardware telemetry is simulated.** Physical ESP32 BLE/Wi-Fi/serial communication and sensor drivers are not implemented.

## Product scope
- Elevated heart rate is context only; it is not a medical diagnosis or panic confirmation.
- The app may display emergency alerts and communication UI, but it does not place calls or dispatch emergency services.
- Demo mode is in-memory and is not a substitute for authenticated Supabase operation.
- Local automated tests do not prove live database, RLS, Realtime, push-delivery, or cross-device behavior.
