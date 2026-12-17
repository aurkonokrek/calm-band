import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calm_band/app/di/app_providers.dart';
import 'package:calm_band/core/widgets/account_settings_section.dart';
import 'package:calm_band/core/config/supabase_config.dart';
import 'package:calm_band/data/repositories/supabase_alert_repository.dart';
import 'package:calm_band/data/repositories/supabase_connections_repository.dart';
import 'package:calm_band/data/repositories/supabase_emergency_contact_repository.dart';
import 'package:calm_band/data/repositories/supabase_messaging_repository.dart';
import 'package:calm_band/data/repositories/supabase_notification_center_repository.dart';
import 'package:calm_band/domain/entities/biometric_reading.dart';
import 'package:calm_band/domain/entities/emergency_contact.dart';
import 'package:calm_band/domain/entities/stress_alert.dart';
import 'package:calm_band/domain/entities/user_profile.dart';
import 'package:calm_band/features/auth_onboarding/presentation/screens/auth_screen.dart';
import 'package:calm_band/features/wearer_dashboard/presentation/widgets/connected_user_picker_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('SupabaseConfig uses the existing project by default', () {
    expect(SupabaseConfig.url, 'https://psrpnblsqwkiveppvirk.supabase.co');
    expect(SupabaseConfig.isConfigured, isTrue);
    expect(SupabaseConfig.publishableKey, startsWith('sb_publishable_'));
    expect(SupabaseConfig.publishableKey, isNot(startsWith('sb_secret_')));
  });

  test('SupabaseConfig rejects invalid URLs and secret keys', () {
    expect(
      SupabaseConfig.isValidConfiguration(
        'https://example.supabase.co',
        'sb_publishable_client_key',
      ),
      isTrue,
    );
    expect(
      SupabaseConfig.isValidConfiguration(
        'https://example.supabase.co',
        'sb_secret_do_not_use_in_client',
      ),
      isFalse,
    );
    expect(
      SupabaseConfig.isValidConfiguration(
        'https://example.supabase.co',
        'eyJhbGci.eyJyb2xlIjoiYW5vbiJ9.signature',
      ),
      isTrue,
    );
    expect(
      SupabaseConfig.isValidConfiguration(
        'https://example.supabase.co',
        'eyJhbGci.eyJyb2xlIjoic2VydmljZV9yb2xlIn0.signature',
      ),
      isFalse,
    );
    expect(
      SupabaseConfig.isValidConfiguration(
        'not-a-url',
        'sb_publishable_client_key',
      ),
      isFalse,
    );
  });

  test(
    'SupabaseEmergencyContactRepository serializes and deserializes contacts',
    () {
      const contact = EmergencyContact(
        id: 'c-1',
        name: 'Maya Lin',
        phoneNumber: '+1 555 0101',
        relationship: 'Sister',
        priorityOrder: 1,
        isPrimary: true,
        canReceiveAutomaticPanicAlerts: true,
        canReceiveManualSos: true,
        contactUserId: 'user-maya-1',
      );

      final map = SupabaseEmergencyContactRepository.toMap(
        wearerId: 'w-1',
        contact: contact,
      );
      expect(map['wearer_id'], 'w-1');
      expect(map['is_primary'], isTrue);
      expect(map['contact_user_id'], 'user-maya-1');

      final roundTrip = SupabaseEmergencyContactRepository.fromMap(map);
      expect(roundTrip.id, 'c-1');
      expect(roundTrip.name, 'Maya Lin');
      expect(roundTrip.phoneNumber, '+1 555 0101');
      expect(roundTrip.isPrimary, isTrue);
      expect(roundTrip.contactUserId, 'user-maya-1');
    },
  );

  test('SupabaseAlertRepository serializes and deserializes alerts', () {
    final now = DateTime.utc(2026, 12, 16, 4, 30);
    final alert = StressAlert(
      id: 'a-1',
      wearerId: 'w-1',
      triggerSource: AlertTriggerSource.manualSos,
      status: AlertStatus.dispatched,
      createdAt: now,
      requiresConfirmation: false,
      dispatchedAt: now,
      notifiedContactIds: const ['c-1'],
      note: 'Manual SOS test',
      isSimulated: false,
      triggerReading: BiometricReading(
        timestamp: now,
        heartRateBpm: 118,
        stressScore: 70,
        stressLevel: PhysiologicalStressLevel.elevated,
      ),
    );

    final map = SupabaseAlertRepository.toInsertMap(
      wearerId: 'w-1',
      alert: alert,
    );
    expect(map['trigger_source'], 'manual_sos');
    expect(map['status'], 'dispatched');
    expect(map['heart_rate_snapshot_bpm'], 118);

    final parsed = SupabaseAlertRepository.fromMap(map);
    expect(parsed.id, 'a-1');
    expect(parsed.triggerSource, AlertTriggerSource.manualSos);
    expect(parsed.status, AlertStatus.dispatched);
    expect(parsed.triggerReading?.heartRateBpm, 118);
  });

  test('Supabase providers return null in unauthenticated/mock mode', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(supabaseAuthRepositoryProvider), isNull);
    expect(container.read(authenticatedUserIdProvider), isNull);
    expect(container.read(supabaseAlertRepositoryProvider), isNull);
    expect(container.read(supabaseEmergencyContactRepositoryProvider), isNull);
    expect(await container.read(authSessionProvider.future), isNull);
    expect(await container.read(userProfileProvider.future), isNull);
  });

  test('UserProfile.fromMap maps profile fields and role flags', () {
    final profile = UserProfile.fromMap({
      'id': 'u-1',
      'full_name': 'Alex Rivera',
      'email': 'alex@example.com',
      'can_act_as_wearer': true,
      'can_act_as_contact': false,
    });

    expect(profile.id, 'u-1');
    expect(profile.fullName, 'Alex Rivera');
    expect(profile.email, 'alex@example.com');
    expect(profile.canActAsWearer, isTrue);
    expect(profile.canActAsContact, isFalse);
  });

  testWidgets(
    'AuthScreen does not misreport an uninitialized client as demo mode',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AuthScreen())),
      );
      expect(find.text('Sign In to Calm Band'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Need an account? Sign up'), findsOneWidget);
      expect(find.textContaining('temporarily unavailable'), findsOneWidget);
      expect(find.textContaining('Running in local demo mode'), findsNothing);
    },
  );

  testWidgets(
    'AccountSettingsSection distinguishes signed-out from demo mode',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: AccountSettingsSection())),
        ),
      );
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Not signed in'), findsOneWidget);
      expect(find.text('Local Demo Mode'), findsNothing);
    },
  );

  test('UsernameValidator normalizes and validates usernames', () {
    expect(UsernameValidator.normalize(' @Mark_Aurko '), 'mark_aurko');
    expect(UsernameValidator.validate('mark_aurko'), isNull);
    expect(UsernameValidator.validate('ab'), isNotNull);
    expect(UsernameValidator.validate('bad-name!'), isNotNull);
  });

  test('PublicUserSummary and AppNotificationItem map cleanly', () {
    final user = PublicUserSummary.fromMap({
      'id': 'u-2',
      'full_name': 'Pretty',
      'username': 'pretty',
      'calmband_id': 'CB-123456',
    });
    expect(user.displayName, 'Pretty');
    expect(user.calmbandId, 'CB-123456');

    final notif = AppNotificationItem.fromMap({
      'id': 'n-1',
      'type': 'connection_request',
      'title': 'New Connection Request',
      'body': 'Mark wants to connect.',
      'is_read': false,
      'route': '/connections',
      'created_at': '2026-12-17T00:00:00Z',
    });
    expect(notif.isRead, isFalse);
    expect(notif.route, '/connections');
  });

  testWidgets('ConnectedUserPickerDialog renders empty state cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: ConnectedUserPickerDialog())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Select Connected Account'), findsOneWidget);
    expect(find.text('Open Connections'), findsOneWidget);
  });

  test('ConversationSummary and ChatMessage map cleanly', () {
    final conv = ConversationSummary.fromMap({
      'id': 'conv-1',
      'kind': 'emergency',
      'alert_id': 'alert-1',
      'updated_at': '2026-12-17T00:00:00Z',
    });
    expect(conv.isEmergency, isTrue);
    expect(conv.alertId, 'alert-1');

    final msg = ChatMessage.fromMap({
      'id': 'msg-1',
      'conversation_id': 'conv-1',
      'sender_id': 'user-1',
      'body': 'Are you okay?',
      'created_at': '2026-12-17T00:01:00Z',
    });
    expect(msg.body, 'Are you okay?');
    expect(msg.senderId, 'user-1');
  });

  test('ConversationSummary maps direct and emergency previews', () {
    final direct = ConversationSummary.fromMap({
      'id': 'conv-direct',
      'kind': 'direct',
      'updated_at': '2026-12-17T00:00:00Z',
      'last_message': 'See you soon',
      'last_message_at': '2026-12-17T00:01:00Z',
    });
    expect(direct.isEmergency, isFalse);
    expect(direct.lastMessage, 'See you soon');

    final emergency = ConversationSummary.fromMap({
      'id': 'conv-emergency',
      'kind': 'emergency',
      'alert_id': 'alert-1',
      'updated_at': '2026-12-17T00:00:00Z',
    });
    expect(emergency.isEmergency, isTrue);
    expect(emergency.alertId, 'alert-1');
    expect(emergency.lastMessage, isNull);
  });
}
