# Calm Band — Supabase Backend Setup

## Source locations
- SQL migrations: `Backend/migrations/001_initial_schema.sql` through `007_profile_connections_and_messaging_hardening.sql`.
- Edge Function: `supabase/functions/send-alert-push/index.ts`.

Do not treat source files or an earlier deployment mention as proof that the target project is currently migrated or deployed.

## Migration order
Apply all migrations in numeric order to the target project before enabling cloud mode. Migration 006 adds separate direct and alert-scoped conversations and Realtime publication for messages/conversations.

## Flutter configuration
Use public client configuration through Dart defines:
```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

Never place the service-role key in a Flutter build.

## Edge Function secrets
Configure only inside the Supabase project as secrets:
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_CLIENT_EMAIL`
- `FIREBASE_PRIVATE_KEY`
- Optional `WNS_PACKAGE_SID`
- Optional `WNS_CLIENT_SECRET`

The private Firebase key and WNS secret must never be committed or bundled in the client.

## Messaging and authorization
- Direct conversations require an accepted `user_connections` relationship.
- Emergency conversations are scoped to a `stress_alerts.id` and created only for the alert wearer or authorized alert recipient.
- Message, participant, and conversation policies rely on authenticated Supabase sessions and RLS.

Deploying, JWT verification, Edge Function secrets, Realtime RLS, and cross-device behavior require live Supabase verification.

## Migration 007

`007_profile_connections_and_messaging_hardening.sql` adds `get_connected_profiles()` as an authenticated narrow RPC for accepted connections. It avoids widening `public.profiles` RLS and exposing email or preference fields to connected users.

It also adds an explicit conversation-participant lookup index and documents the emergency-conversation authorization invariant. This migration is source work and must be applied only through the user's approved Supabase migration process.
