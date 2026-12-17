import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Windows Push Notification Services (WNS) channel adapter.
///
/// Remote WNS push delivery while the app is closed requires MSIX packaging
/// with a registered Package Family Name (PFN) and Partner Center WNS
/// credentials. When running unpackaged, [requestWnsChannelUri] returns `null`
/// and surfaces a clear status without crashing.
class WindowsPushService {
  static const MethodChannel _channel = MethodChannel(
    'com.calmband.app/windows_push',
  );

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Requests a WNS PushNotificationChannel URI from the Windows native layer.
  /// Returns `null` if running unpackaged or if WNS is unavailable.
  Future<String?> requestWnsChannelUri() async {
    if (!isSupported) return null;
    try {
      final uri = await _channel.invokeMethod<String>('requestChannelUri');
      if (uri == null || uri.isEmpty) return null;
      return uri;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
