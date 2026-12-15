import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di/app_providers.dart';

/// Shared AppBar action button cycling Light, Dark, and System theme modes.
class ThemeModeToggleButton extends ConsumerWidget {
  const ThemeModeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return IconButton(
      tooltip: switch (themeMode) {
        ThemeMode.system => 'Theme: System (tap for Light)',
        ThemeMode.light => 'Theme: Light (tap for Dark)',
        ThemeMode.dark => 'Theme: Dark (tap for System)',
      },
      onPressed: () {
        final nextMode = switch (themeMode) {
          ThemeMode.system => ThemeMode.light,
          ThemeMode.light => ThemeMode.dark,
          ThemeMode.dark => ThemeMode.system,
        };
        ref.read(themeModeProvider.notifier).state = nextMode;
      },
      icon: Icon(switch (themeMode) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      }),
    );
  }
}
