import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A full-screen page with the theme background and the app's standard
/// horizontal padding.
class Screen extends StatelessWidget {
  const Screen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context).theme;
    return ColoredBox(
      color: theme.bg,
      child: SafeArea(
        top: true,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: child,
        ),
      ),
    );
  }
}
