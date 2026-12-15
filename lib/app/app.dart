import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'di/app_providers.dart';
import 'router/app_router.dart';
import 'router/route_names.dart';
import 'theme/app_theme.dart';

/// Root widget configuring the Material 3 themes, theme mode, and routing.
class WearableStressAlertApp extends ConsumerWidget {
  const WearableStressAlertApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Panic Detection & Alert',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      initialRoute: RouteNames.onboarding,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
