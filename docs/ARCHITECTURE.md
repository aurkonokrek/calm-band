# Calm Band — Architecture

## 1. Feature-First Structure (`lib/`)
- `app/`: `CalmBandApp` (`app.dart`), `AppRouter` (`router/app_router.dart`), `RouteNames` (`router/route_names.dart`), Riverpod DI (`di/app_providers.dart`), and Direction C theme (`theme/`).
- `core/`: Config (`supabase_config.dart`), constants (`detection_config.dart`), shared widgets (`AccountSettingsSection`, `NotificationSettingsSection`, `ResponsiveContentContainer`, `StatusBadge`).
- `domain/`: Entities (`StressAlert`, `EmergencyContact`, `BiometricReading`, `UserProfile`, `WearableStatus`) and repository interfaces (`WearableTelemetryRepository`).
- `data/`:
  - `datasources/mock/`: `MockWearableSimulator` (simulated telemetry & panic detection).
  - `repositories/`: `SupabaseAuthRepository`, `SupabaseAlertRepository`, `SupabaseEmergencyContactRepository`, `SupabaseConnectionsRepository`, `SupabaseNotificationCenterRepository`, `SupabaseMessagingRepository`, `SupabasePushTokenRepository`, `WearableTelemetryRepositoryImpl`, plus local Demo Mode fallbacks.
  - `services/`: `FcmPushService`, `WindowsPushService`, `MockAlertNotificationGateway`.
- `features/`:
  - `auth_onboarding/`: `OnboardingScreen`, `RoleSelectionScreen`, `AuthScreen`.
  - `wearer_dashboard/`: `WearerHomeScreen`, `WearerMonitorTab`, `WearerAlertsTab`, `WearerContactsTab`, `WearerSettingsScreen`, `DevicePairingScreen`, `DeviceManagementScreen`.
  - `emergency_contact_dashboard/`: `EmergencyContactHomeScreen`, `ContactWearerStatusTab`, `ContactAlertsTab`, `AlertDetailScreen`, `ContactSettingsScreen`.
  - `connections/`: `ConnectionsScreen`.
  - `notifications/`: `NotificationCenterScreen`.
  - `messaging/`: `ConversationsScreen`, `ChatScreen`.

## 2. State Management & Data Flow
- Riverpod (`app_providers.dart`) manages authentication (`authSessionProvider`, `authenticatedUserIdProvider`, `userProfileProvider`), alerts (`alertsProvider` with Supabase Realtime `watchAlerts()`), contacts (`emergencyContactsProvider`), notifications (`notificationsStreamProvider`), and wearable telemetry (`wearableStateProvider`).
- Supabase configuration is initialized before `runApp` and shared through `supabaseClientProvider`. Being signed out does not imply demo mode; local demo mode is explicit via `CALM_BAND_DEMO_MODE=true`.
- Authenticated repositories provide persistent Supabase-backed profiles, alerts, contacts, connections, notification center records, push tokens, direct conversations, and emergency alert-scoped conversations.
- Direct conversations and emergency-scoped conversations are intentionally separate database capabilities and share the messaging UI only through `kind`/`alert_id` distinctions.
- Live database behavior is not considered verified until migrations, RLS, Realtime, authentication, and cross-device flows are tested externally.
