import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di/app_providers.dart';
import '../../app/router/route_names.dart';
import '../../core/config/supabase_config.dart';
import '../../core/widgets/settings_section.dart';

/// Shared Account section for Wearer and Emergency Contact settings screens.
class AccountSettingsSection extends ConsumerStatefulWidget {
  const AccountSettingsSection({super.key});

  @override
  ConsumerState<AccountSettingsSection> createState() =>
      _AccountSettingsSectionState();
}

class _AccountSettingsSectionState
    extends ConsumerState<AccountSettingsSection> {
  bool _isSigningOut = false;
  bool _isRegisteringPush = false;

  Future<void> _enablePushNotifications() async {
    final fcm = ref.read(fcmPushServiceProvider);
    final tokenRepo = ref.read(supabasePushTokenRepositoryProvider);
    final userId = ref.read(authenticatedUserIdProvider);
    if (!fcm.isSupported || tokenRepo == null || userId == null) return;

    setState(() => _isRegisteringPush = true);
    try {
      final settings = await fcm.requestPermission();
      if (settings?.authorizationStatus == AuthorizationStatus.denied) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification permission denied on this device.'),
          ),
        );
        return;
      }
      final token = await fcm.getToken();
      if (token != null && token.isNotEmpty) {
        await tokenRepo.upsertToken(
          userId: userId,
          token: token,
          platform: 'android',
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Push notifications enabled.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to register push notifications right now.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isRegisteringPush = false);
    }
  }

  Future<void> _signOut() async {
    final authRepo = ref.read(supabaseAuthRepositoryProvider);
    if (authRepo == null) return;

    setState(() => _isSigningOut = true);
    try {
      final fcm = ref.read(fcmPushServiceProvider);
      final tokenRepo = ref.read(supabasePushTokenRepositoryProvider);
      final userId = ref.read(authenticatedUserIdProvider);
      if (fcm.isSupported && tokenRepo != null && userId != null) {
        final token = await fcm.getToken();
        if (token != null && token.isNotEmpty) {
          await tokenRepo
              .deactivateToken(userId: userId, token: token)
              .catchError((_) {});
        }
      }
      await authRepo.signOut();
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(RouteNames.roleSelection, (_) => false);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to sign out right now. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authenticatedUserIdProvider);
    final authRepo = ref.watch(supabaseAuthRepositoryProvider);
    final email = authRepo?.currentUser?.email;

    if (userId != null && authRepo != null) {
      final fcmSupported = ref.watch(fcmPushServiceProvider).isSupported;
      final profile = ref.watch(userProfileProvider).valueOrNull;
      final calmbandId = profile?.calmbandId;
      final username = profile?.username;
      return SettingsSection(
        title: 'Account',
        children: [
          SettingsTile(
            icon: Icons.verified_user_outlined,
            title: email ?? 'Signed In',
            subtitle: username != null && username.isNotEmpty
                ? '@$username • Authenticated Supabase session'
                : 'Authenticated Supabase session',
          ),
          if (calmbandId != null && calmbandId.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text('Calm Band ID: $calmbandId'),
              subtitle: const Text('Tap to copy your ID for connections'),
              trailing: const Icon(Icons.copy, size: 18),
              onTap: () {
                Clipboard.setData(ClipboardData(text: calmbandId));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Copied $calmbandId')));
              },
            ),
          SettingsTile(
            icon: Icons.people_outline,
            title: 'Connections',
            subtitle: 'Find people by @username or Calm Band ID',
            onTap: () =>
                Navigator.of(context).pushNamed(RouteNames.connections),
          ),
          SettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Notification Center',
            subtitle: 'View connection requests and emergency alerts',
            onTap: () =>
                Navigator.of(context).pushNamed(RouteNames.notifications),
          ),
          if (fcmSupported)
            ListTile(
              leading: _isRegisteringPush
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.notifications_active_outlined),
              title: Text(
                _isRegisteringPush
                    ? 'Enabling Push Notifications...'
                    : 'Enable Push Notifications',
              ),
              subtitle: const Text(
                'Register this Android device for emergency alerts',
              ),
              onTap: _isRegisteringPush ? null : _enablePushNotifications,
            ),
          ListTile(
            leading: _isSigningOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            title: Text(_isSigningOut ? 'Signing out...' : 'Sign Out'),
            onTap: _isSigningOut ? null : _signOut,
          ),
        ],
      );
    }

    final title = SupabaseConfig.isDemoMode
        ? 'Local Demo Mode'
        : ref.watch(supabaseInitializationFailedProvider)
        ? 'Account service unavailable'
        : 'Not signed in';
    final subtitle = SupabaseConfig.isDemoMode
        ? 'Demo-only local session. Sign in to sync with Supabase.'
        : 'Sign in to sync alerts and contacts with Supabase';

    return SettingsSection(
      title: 'Account',
      children: [
        SettingsTile(
          icon: Icons.person_outline,
          title: title,
          subtitle: subtitle,
          onTap: () => Navigator.of(context).pushNamed(RouteNames.auth),
        ),
      ],
    );
  }
}
