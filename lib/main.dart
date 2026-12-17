import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'data/services/fcm_push_service.dart';
import 'app/di/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  var supabaseInitializationFailed = false;
  if (!SupabaseConfig.isDemoMode) {
    if (!SupabaseConfig.isConfigured) {
      supabaseInitializationFailed = true;
    } else {
      try {
        await Supabase.initialize(
          url: SupabaseConfig.url,
          publishableKey: SupabaseConfig.publishableKey,
        );
      } catch (_) {
        supabaseInitializationFailed = true;
      }
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        supabaseInitializationFailedProvider.overrideWithValue(
          supabaseInitializationFailed,
        ),
      ],
      child: const CalmBandApp(),
    ),
  );
}
