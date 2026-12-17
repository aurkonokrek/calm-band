import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di/app_providers.dart';
import '../../data/services/windows_push_service.dart';
import 'settings_section.dart';

/// Unified Notification Settings section for both Android (FCM) and
/// Windows (WNS + Supabase preference sync).
class NotificationSettingsSection extends ConsumerStatefulWidget {
  const NotificationSettingsSection({super.key});

  @override
  ConsumerState<NotificationSettingsSection> createState() =>
      _NotificationSettingsSectionState();
}

class _NotificationSettingsSectionState
    extends ConsumerState<NotificationSettingsSection> {
  final WindowsPushService _windowsPush = WindowsPushService();
  bool _isBusy = false;
  String? _statusNote;
  String? _errorMessage;
  String _notificationStatus = 'DISABLED';

  Future<void> _toggleNotifications(bool enable) async {
    final userId = ref.read(authenticatedUserIdProvider);
    final authRepo = ref.read(supabaseAuthRepositoryProvider);
    final tokenRepo = ref.read(supabasePushTokenRepositoryProvider);
    final fcm = ref.read(fcmPushServiceProvider);

    if (userId == null || authRepo == null) {
      setState(() {
        _errorMessage = 'Sign in to manage remote emergency notifications.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusNote = null;
    });

    try {
      if (enable) {
        if (fcm.isSupported) {
          final settings = await fcm.requestPermission();
          if (settings?.authorizationStatus == AuthorizationStatus.denied) {
            setState(() {
              _notificationStatus = 'DISABLED';
              _errorMessage = 'Notification permission denied. Enable notifications for Calm Band in Android System Settings.';
            });
            return;
          }
          final token = await fcm.getToken();
          if (token != null && token.isNotEmpty && tokenRepo != null) {
            await tokenRepo.upsertToken(
              userId: userId,
              token: token,
              platform: 'android',
            );
            _notificationStatus = 'ENABLED';
            _statusNote = 'ENABLED — Permission granted and device registered.';
          } else {
            _notificationStatus = 'SETUP INCOMPLETE';
            _errorMessage = 'SETUP INCOMPLETE — Permission granted, but FCM device registration failed. Tap Retry.';
          }
        } else if (_windowsPush.isSupported) {
          final channelUri = await _windowsPush.requestWnsChannelUri();
          if (channelUri != null && tokenRepo != null) {
            await tokenRepo.upsertToken(
              userId: userId,
              token: channelUri,
              platform: 'windows',
            );
            _statusNote = 'Windows WNS push channel registered.';
          } else {
            _statusNote = 'Preference saved. Remote WNS push requires MSIX packaging & Partner Center WNS setup.';
          }
        }
      } else {
        if (fcm.isSupported && tokenRepo != null) {
          final token = await fcm.getToken();
          if (token != null && token.isNotEmpty) {
            await tokenRepo
                .deactivateToken(userId: userId, token: token)
                .catchError((_) {});
          }
        }
        _notificationStatus = 'DISABLED';
        _statusNote = 'DISABLED — Remote emergency notifications disabled.';
      }

      await authRepo.updateNotificationsEnabled(
        userId: userId,
        enabled: enable,
      );
      ref.invalidate(userProfileProvider);
    } catch (_) {
      setState(() {
        _notificationStatus = 'SETUP INCOMPLETE';
        _errorMessage = 'SETUP INCOMPLETE — Unable to complete notification registration. Tap Retry.';
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authenticatedUserIdProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final isEnabled = profileAsync.valueOrNull?.notificationsEnabled ?? false;
    final platformName =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
        ? 'Windows (WNS)'
        : 'Android (FCM)';

    return SettingsSection(
      title: 'Notifications',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            'Calm Band uses notifications to inform your trusted contacts when you need support.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        SwitchListTile(
          secondary: _isBusy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  isEnabled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                ),
          title: const Text('Emergency Push Notifications'),
          subtitle: Text(
            userId == null
                ? 'Sign in to enable $platformName emergency alerts'
                : (isEnabled
                      ? 'Enabled on $platformName'
                      : 'Disabled on $platformName'),
          ),
          value: userId != null && isEnabled,
          onChanged: _isBusy || userId == null ? null : _toggleNotifications,
        ),
        if (_statusNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              _statusNote!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ),
                if (_notificationStatus == 'SETUP INCOMPLETE')
                  TextButton(
                    onPressed: _isBusy
                        ? null
                        : () => _toggleNotifications(true),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
