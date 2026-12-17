# Calm Band — Supabase Backend Setup

## Source locations
- SQL migrations: `Backend/migrations/001_initial_schema.sql` through `007_profile_connections_and_messaging_hardening.sql`.
- Edge Function: `supabase/functions/send-alert-push/index.ts`.

Do not treat source files or an earlier deployment mention as proof that the target project is currently migrated or deployed.

## Migration order
Apply the migrations in order using the timestamped files under `supabase/migrations/`. The remote Calm Band project is tracked through migration 007. The descriptive `Backend/migrations/` files document the same schema progression.

## Flutter configuration
The Android application includes its existing Calm Band project URL and client publishable key by default. Ordinary users do not need to configure environment variables. Optional staging/development overrides use public client values only:
```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

Never place the service-role key in a Flutter build. The client validator accepts `sb_publishable_` keys or legacy JWT keys with the `anon` role, and rejects secret keys or service-role JWTs. Demo mode is opt-in via `--dart-define=CALM_BAND_DEMO_MODE=true`.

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

The live Supabase deployment, Edge Function, RLS, and Realtime configuration are verified. Cross-account messaging and push delivery still require physical-device testing.

## Migration 007

`007_profile_connections_and_messaging_hardening.sql` adds `get_connected_profiles()` as an authenticated narrow RPC for accepted connections. It avoids widening `public.profiles` RLS and exposing email or preference fields to connected users. It is applied and tracked in remote migration history as `20261217064100`.

It also adds an explicit conversation-participant lookup index and documents the emergency-conversation authorization invariant. The canonical CLI migration is `supabase/migrations/20261217064100_profile_connections_and_messaging_hardening.sql`.
