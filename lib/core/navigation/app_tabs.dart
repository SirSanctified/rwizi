import 'package:material_ui/material_ui.dart';

/// The tabs, in the order the bar shows them.
enum AppTab { home, activity, card, profile }

/// Lets a screen inside a tab switch tabs, such as Home's "See all", without
/// importing the shell: features depend on core, never on app/.
///
/// TabShell puts this above its tab Navigators, so every route pushed inside
/// a tab can reach it.
class AppTabs extends InheritedWidget {
  const AppTabs({required this.select, required super.child, super.key});

  final ValueChanged<AppTab> select;

  /// Switches to [tab]. Does nothing outside the shell (in a widget test,
  /// for example).
  static void go(BuildContext context, AppTab tab) {
    // get…, not depend…: callers only call it, so they never need rebuilding
    // when the shell rebuilds.
    context.getInheritedWidgetOfExactType<AppTabs>()?.select(tab);
  }

  @override
  bool updateShouldNotify(AppTabs oldWidget) => false;
}
