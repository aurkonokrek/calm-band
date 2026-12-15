import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_spacing.dart';

/// Centers content up to [AppSpacing.maxContentWidth] on wide screens (tablet/web)
/// while remaining full-width on compact mobile viewports.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
