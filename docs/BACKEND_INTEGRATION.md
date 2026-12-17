# Calm Band — Backend Integration (Supabase)

## Environment configuration
Pass only public Supabase client configuration via `--dart-define`; never use a service-role key in Flutter:

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

`SUPABASE_ANON_KEY` remains supported as a backward-compatible fallback. If neither key is configured, `SupabaseConfig.isConfigured` is false and the app runs in local demo mode.

## Database schema and migrations
SQL migrations are located in `Backend/migrations/`:
- `001_initial_schema.sql`: profiles, emergency contacts, invitations, alerts, recipients, readings, and devices.
- `002_rls_and_functions.sql`: RLS, role protection, alert lifecycle RPCs, and alert Realtime publication.
- `003_fcm_and_contact_linking.sql`: FCM tokens and contact invitation linking.
- `004_windows_wns_and_notification_prefs.sql`: notification preferences and Windows support.
- `005_identity_connections_notifications.sql`: usernames, Calm Band IDs, connections, and persistent notifications.
- `006_messaging_and_emergency_chat.sql`: direct and emergency-scoped conversations, messages, RLS, and Realtime publication.

## Implemented repository integrations
- Supabase authentication and profiles.
- Supabase emergency contacts and alert repositories.
- Connections, notifications, push tokens, contact invitations, and messaging repositories.
- Direct-messaging RPC requires accepted account connections.
- Emergency-messaging RPC requires authorization for the referenced alert.

## Notification separation
Supabase Realtime synchronizes alert/message state. FCM/WNS delivery is a separate Edge Function responsibility and requires private server credentials configured only in Supabase secrets.

Deployment and live RLS/Realtime/push behavior have not been verified solely from source or migration files.
