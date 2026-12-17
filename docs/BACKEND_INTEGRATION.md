# Calm Band — Backend Integration (Supabase)

## Environment configuration
Pass only public Supabase client configuration via `--dart-define`; never use a service-role key in Flutter:

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

Android builds include the existing Calm Band project URL and client publishable key by default. Compile-time values override that default for other environments. `SUPABASE_ANON_KEY` remains supported only for legacy anon JWTs. Demo mode is opt-in with `--dart-define=CALM_BAND_DEMO_MODE=true`; missing or failed backend initialization is shown as an unavailable service, not a successful demo login.

## Database schema and migrations
SQL migrations are located in `Backend/migrations/`:
- `001_initial_schema.sql`: profiles, emergency contacts, invitations, alerts, recipients, readings, and devices.
- `002_rls_and_functions.sql`: RLS, role protection, alert lifecycle RPCs, and alert Realtime publication.
- `003_fcm_and_contact_linking.sql`: FCM tokens and contact invitation linking.
- `004_windows_wns_and_notification_prefs.sql`: notification preferences and Windows support.
- `005_identity_connections_notifications.sql`: usernames, Calm Band IDs, connections, and persistent notifications.
- `006_messaging_and_emergency_chat.sql`: direct and emergency-scoped conversations, messages, RLS, and Realtime publication.
- `007_profile_connections_and_messaging_hardening.sql`: authenticated connected-profile lookup and messaging participant index.

## Implemented repository integrations
- Supabase authentication and profiles.
- Supabase emergency contacts and alert repositories.
- Connections, notifications, push tokens, contact invitations, and messaging repositories.
- Direct-messaging RPC requires accepted account connections.
- Emergency-messaging RPC requires authorization for the referenced alert.

## Notification separation
Supabase Realtime synchronizes alert/message state. FCM/WNS delivery is a separate Edge Function responsibility and requires private server credentials configured only in Supabase secrets.

The live Supabase project has migrations through `007`, RLS enabled on all 14 public application tables, and Realtime publication for connection requests, conversations, messages, notifications, and alerts. Cross-account Realtime and FCM delivery still require device testing.
